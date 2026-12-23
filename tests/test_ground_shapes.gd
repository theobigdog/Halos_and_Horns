# Ground pieces (Dec 22): playground bark chips, round corners, and a side cropped off.
#   godot --headless -s res://tests/test_ground_shapes.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const BarkChips = preload("res://scripts/bark_chips.gd")
const Outline = preload("res://scripts/ground_outline.gd")

var main: Node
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


func look(kind: String) -> int:
	return GroundBlock.KINDS.keys().find(kind)


func _run() -> void:
	await frames(5)
	main.open_editor()
	await frames(5)
	_chips()
	_keys()
	_outlines()
	await _solids()
	_heights()
	await _creative()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- playground bark chips ----

func _chips() -> void:
	var p: Dictionary = MapData.clean({"pieces": [{"type": "ground", "look": look("bark_chips"), "size": [6, 0.2, 4], "pos": [0, 0, 0]}]})["pieces"][0]
	check(GroundBlock.kind_of(p) == "bark_chips" and GroundBlock.label("bark_chips") == "Playground bark chips", "bark chips are a ground kind a map keeps")
	var ed = main.editor
	check(ed._palette_buttons.any(func(e): return e[4] == "ground:bark_chips" and "chips" in e[1]) and FileAccess.file_exists("res://assets/thumbs/ground_bark_chips.png"),
			"...in the palette, with a picture")
	for q in 3:
		var loose := BarkChips.extras(Vector3(6, 0.2, 4), q)
		var n: int = loose[0][0].instance_count if loose.size() > 0 else 0
		check(n == [0, 192, 576][q], "...%d loose chips on it at quality %d" % [n, q])
	check(BarkChips.extras(Vector3(200, 0.2, 200), 2)[0][0].instance_count <= BarkChips.MOST[2], "...and a huge block stops at %d" % BarkChips.MOST[2])
	var node: Node3D = GroundBlock.from_piece(p)
	var solid: CollisionShape3D = node.find_children("*", "CollisionShape3D", true, false)[0]
	check(solid.shape is BoxShape3D and (solid.shape as BoxShape3D).size.is_equal_approx(Vector3(6, 0.2, 4)), "...solid as any plain block: the loose chips are only for show")
	node.free()


# ---- round corners and crops ----

func _piece(kind: String, size: Array, more := {}) -> Dictionary:
	var p := {"type": "ground", "look": look(kind), "size": size, "pos": [0, 0, 0]}
	p.merge(more, true)
	return MapData.clean({"pieces": [p]})["pieces"][0]


func _keys() -> void:
	check(_piece("grass", [4, 0.3, 4], {"round": 40}).get("round") == 40 and _piece("grass", [4, 0.3, 4], {"round": [40, 40, 40, 40]}).get("round") == 40,
			"round corners are kept in the map, one number when all four are the same")
	check(_piece("grass", [4, 0.3, 4], {"round": [100, 0, 30, 0]}).get("round") == [100, 0, 30, 0], "...or a number a corner")
	var plain := _piece("grass", [4, 0.3, 4], {"round": 0, "crop": [0, 0, 0, 0]})
	check(not plain.has("round") and not plain.has("crop"), "...and nothing at all for a plain block")
	for bad in ["x", null, [1, 2], {}, [NAN, 0, 0, 0], -50]:
		var q := _piece("grass", [4, 0.3, 4], {"round": bad, "crop": bad})
		check(not q.has("round") and not q.has("crop"), "...rubbish is dropped (%s)" % [bad])
	check(_piece("grass", [4, 0.3, 4], {"round": 900}).get("round") == 100, "...and too much is as round as it goes")
	var much := _piece("asphalt", [4, 0.3, 4], {"crop": [3, 0.5, 3, 9]})
	check(much["crop"][0] + much["crop"][2] <= 3.901 and much["crop"][1] + much["crop"][3] <= 3.901, "a crop always leaves some of the block (%s)" % [much["crop"]])
	for kind in ["edge_books", "grave_mound", "cloud_white" if GroundBlock.KINDS.has("cloud_white") else "grave_mound", GroundBlock.EDGINGS[0], GroundBlock.BORDERS[0]]:
		var r := _piece(kind, [4, 0.3, 4], {"round": 50, "crop": [0, 1, 0, 0]})
		check(not r.has("round") and not r.has("crop"), "%s takes neither" % kind)
	for t in ["ice", "water"]:
		var w: Dictionary = MapData.clean({"pieces": [{"type": t, "size": [4, 0.06, 4], "pos": [0, 0, 0], "round": 60, "crop": [1, 0, 0, 0]}]})["pieces"][0]
		check(w.get("round") == 60 and not w.has("crop"), "%s takes round corners, not a crop" % t)


func _tops(node: Node3D) -> PackedVector3Array:
	var mi: MeshInstance3D = node.find_child("Block", true, false)
	return mi.mesh.get_faces()


func _outlines() -> void:
	# a circle: every drawn point inside it, and it reaches it all round, with no steps
	var c: Node3D = GroundBlock.from_piece(_piece("grass", [6, 0.3, 6], {"round": 100}))
	var far := 0.0
	var ways := {}
	for v in _tops(c):
		var r := Vector2(v.x, v.z).length()
		far = maxf(far, r)
		if r > 2.99:
			ways[int((atan2(v.z, v.x) + PI) / TAU * 36.0) % 36] = true
	check(far < 3.0005 and ways.size() == 36, "a square block at 100%% is a circle: out to %.3f m, all round (%d of 36)" % [far, ways.size()])
	c.free()
	var o: Node3D = GroundBlock.from_piece(_piece("dirt", [8, 0.3, 4], {"round": 100}))
	var worst := 0.0
	for v in _tops(o):
		worst = maxf(worst, pow(v.x / 4.0, 2.0) + pow(v.z / 2.0, 2.0))
	check(worst < 1.001, "...a longer one an oval")
	o.free()
	# a crop: what is left stays exactly where it was
	var full: Node3D = GroundBlock.from_piece(_piece("parking", [14, 0.1, 5.2]))
	var less: Node3D = GroundBlock.from_piece(_piece("parking", [14, 0.1, 5.2], {"crop": [0, 0.45, 0, 0]}))
	var end := -INF
	for v in _tops(less):
		end = maxf(end, v.x)
	check(is_equal_approx(end, 6.55), "a crop takes exactly that much off a side (it ends at %.3f of 7)" % end)
	var a := _stops(full)
	var b := _stops(less)
	check(a.size() == b.size() and a == b and a.size() > 0, "...and the %d wheel stops stay put" % a.size())
	var hard: Node3D = GroundBlock.from_piece(_piece("parking", [14, 0.1, 5.2], {"crop": [0, 1.8, 0, 0]}))
	check(_stops(hard).size() == a.size() - 1, "...one the cut goes through is taken away whole")
	var uv: PackedVector2Array = (less.find_child("Block", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	check(Array(uv).all(func(u: Vector2) -> bool: return Vector2(absf(u.x), u.y).is_equal_approx(Vector2(14, 5.2))), "...with the whole block's pattern")
	for n in [full, less, hard]:
		n.free()


func _stops(node: Node3D) -> Array:
	var out := []
	for m in node.find_children("*", "MultiMeshInstance3D", true, false):
		for i in m.multimesh.instance_count:
			out.append(m.name + str(i))
	for m in node.find_children("*", "MeshInstance3D", true, false):
		if m.name != "Block":
			out.append((m.position * 100.0).round())
	return out


# What is walked on is what is drawn: rays straight down over each piece, by its own outline.
func _solids() -> void:
	var at := Vector3(0, 40, 0)
	for e in [["grass", [6, 0.4, 6], {"round": 100}], ["cobbles", [8, 0.3, 4], {"round": [100, 0, 50, 0]}], ["asphalt", [6, 0.3, 6], {"crop": [1, 0.5, 0, 2]}],
			["dirt", [6, 0.3, 6], {"round": 100, "crop": [0, 0, 3, 0]}], ["grass", [6, 0.3, 6], {"round": 60, "cells": "111111/110011/110011/111111/111111/111111", "cell": 1.0}],
			["water", [6, 0.06, 4], {"round": 100}], ["ice", [5, 0.06, 5], {"round": 40}]]:
		var p: Dictionary
		if e[0] in ["water", "ice"]:
			p = MapData.clean({"pieces": [{"type": e[0], "size": e[1], "pos": [0, 0, 0], "round": e[2]["round"]}]})["pieces"][0]
		else:
			p = _piece(e[0], e[1], e[2])
		var node: Node3D = main.make_water(p) if e[0] == "water" else (main.make_ice(p) if e[0] == "ice" else GroundBlock.from_piece(p))
		root.add_child(node)
		node.global_position = at
		await frames(3)
		var size := MapData.vec(p["size"])
		var rows := str(p.get("cells", "")).split("/")
		var wrong := 0
		var asked := 0
		for i in 41:
			for j in 41:
				var x := (i / 40.0 - 0.5) * (size.x + 0.4)
				var z := (j / 40.0 - 0.5) * (size.z + 0.4)
				var inner: bool = Outline.covers(p, size, Vector2(x, z), 0.03)
				var outer: bool = not Outline.covers(p, size, Vector2(x, z), -0.03)
				if not inner and not outer:
					continue
				var want := inner
				if p.has("cells"):
					var cx := x + size.x * 0.5
					var cz := z + size.z * 0.5
					if absf(cx - roundf(cx)) < 0.03 or absf(cz - roundf(cz)) < 0.03:
						continue
					want = want and GroundBlock.cell_filled(rows, floori(cx), floori(cz))
				var q := PhysicsRayQueryParameters3D.create(at + Vector3(x, 3, z), at + Vector3(x, -2, z))
				var hit := root.world_3d.direct_space_state.intersect_ray(q)
				asked += 1
				if hit.is_empty() == want or (want and absf(hit["position"].y - at.y - (size.y if not e[0] in ["water", "ice"] else size.y * 0.5)) > 0.03):
					wrong += 1
		check(wrong == 0, "%s %s: solid just where it is drawn (%d of %d rays wrong)" % [e[0], e[2].keys(), wrong, asked])
		node.free()


# Where props and players are put: on the block inside its outline, on the floor outside it.
func _heights() -> void:
	var was: Dictionary = main.map_data
	main.map_data = MapData.clean({"size": 40, "pieces": [{"type": "ground", "look": 0, "size": [8, 0.5, 8], "pos": [0, 0, 0], "round": 100, "crop": [0, 2, 0, 0]}]})
	var hs := [main.ground_height(Vector2(0, 0)), main.ground_height(Vector2(-2.4, 2.4)), main.ground_height(Vector2(-3.4, 3.4)), main.ground_height(Vector2(3, 0))]
	main.map_data = was
	check(is_equal_approx(hs[0], 0.5) and is_equal_approx(hs[1], 0.5) and hs[2] < 0.1 and hs[3] < 0.1, "things are set down on it inside the curve, on the floor past it and past a crop %s" % [hs])


# ---- in Creative ----

func _creative() -> void:
	var ed = main.editor
	var gi: int = ed.place("ground:asphalt", Vector3(-30, 0, -30))
	ed.select(gi)
	var pan = ed.outline
	check(pan.slider.is_visible_in_tree() == pan.crop[0].is_visible_in_tree() and pan._rows[0].visible and pan._rows[2].visible, "a ground piece has Round corners and Crop in its panel")
	pan.slider.value = 100
	check(ed.map["pieces"][gi].get("round") == 100 and pan.said.text.contains("Circle") == is_equal_approx(ed.map["pieces"][gi]["size"][0], ed.map["pieces"][gi]["size"][2]),
			"the slider rounds all four (%s)" % pan.said.text)
	pan.corner[1].value = 0
	check(ed.map["pieces"][gi].get("round") == [100, 0, 100, 100] and pan.said.text.contains("Mixed"), "...a box one of them")
	ed.undo()
	check(ed.map["pieces"][gi].get("round") == 100, "...and Ctrl+Z puts it back")
	pan.slider.value = 0
	check(not ed.map["pieces"][gi].has("round"), "...down to square, nothing is left in the map")
	var w0: float = ed._local_box(ed.nodes[gi]).size.x
	pan.crop[1].value = 0.5
	check(ed.map["pieces"][gi].get("crop") == [0.0, 0.5, 0.0, 0.0] and is_equal_approx(ed._local_box(ed.nodes[gi]).size.x, w0 - 0.5), "a crop takes half a meter off its right side")
	var tabs: Array = ed._slab_tabs(ed.piece(gi))
	var sx: float = ed.map["pieces"][gi]["size"][0]
	check(is_equal_approx(tabs[0][2].x - float(ed.map["pieces"][gi]["pos"][0]), sx * 0.5 - 0.5), "...and its pull tab stands at the new edge")
	check(ed.EditorOutline.beyond(ed.piece(gi), 0, 1) == 0.5 and is_equal_approx(ed.EditorOutline.least(ed.piece(gi), 0), 0.6), "...which keeps the crop when it is pulled")
	pan.crop[1].value = 0.0
	check(not ed.map["pieces"][gi].has("crop"), "...back to nothing, and the block is whole")
	# (a block whose last squares lie past its curve or its crop is drawn nowhere and can't be clicked again: Dec 23)
	var li: int = ed.place("ground:asphalt", Vector3(-20, 0, -20))
	ed.select(li)
	ed.set_value(li, "size", Vector3(8, 0.3, 8))
	ed.set_value(li, "cell", 1.0)
	ed.set_value(li, "cells", "10000001/00000000/00000000/00010000/00000000/00000000/00000000/10000001")
	ed.set_value(li, "round", 100)
	ed.set_view(Vector3(-20, 14, -20), -1.5, 0.0)
	await process_frame
	await process_frame
	var lp := MapData.vec(ed.map["pieces"][li]["pos"])
	var was: String = ed.map["pieces"][li]["cells"]
	ed._set_paint("erase")
	ed._paint_begin(ed.camera.unproject_position(lp + Vector3(-0.5, 0.3, -0.5)))
	ed._paint_end()
	ed._set_paint("")
	check(ed.map["pieces"][li]["cells"] == was and not ed.nodes[li].find_children("*", "CollisionShape3D", true, false).is_empty(), "the last square in sight can't be erased, whatever is left outside the curve")
	ed.set_value(li, "round", 0)
	ed.set_value(li, "cells", "00000001/00000001/00000001/00000001/00000001/00000001/00000001/00000001")
	ed.set_value(li, "crop", [0, 1.5, 0, 0])
	check(not ed.map["pieces"][li].has("crop"), "...nor cropped away")
	ed.set_value(li, "crop", [0, 0.5, 0, 0])
	check(ed.map["pieces"][li].get("crop") == [0.0, 0.5, 0.0, 0.0], "...though part of it can")
	for t in ["water", "ice"]:
		var wi: int = ed.place(t, Vector3(-20, 0, -30))
		ed.select(wi)
		check(pan._rows[0].visible and not pan._rows[2].visible, "%s has round corners and no crop" % t)
	var ei: int = ed.place("ground:" + GroundBlock.EDGINGS[0], Vector3(-10, 0, -30))
	ed.select(ei)
	check(not pan._rows[0].visible and not pan._rows[2].visible, "an edging has neither")
