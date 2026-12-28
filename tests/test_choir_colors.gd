# The colors of the opera house's parts and of its chairs (choir_colors.gd, Dec 28). Without a color each is what it always was, mesh for mesh;
# with one only the paint or the cloth changes: no shape, no gilding, no wood, no material. What a map says is checked, and a color survives a
# file, a copy and a change of size. A demon who looks like a colored chair looks like that chair: a practice bot, a player, and that player as
# everybody else is shown him, on every graphics setting.
#   godot --headless --fixed-fps 60 -s res://tests/test_choir_colors.gd
extends "res://tests/test_shoves.gd"

const Colors = preload("res://scripts/choir_colors.gd")
const Pieces = preload("res://scripts/choir_pieces.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Graphics = preload("res://scripts/graphics.gd")
const RED := Color(0.62, 0.07, 0.09)
const HIGH := [["choir_opening", 8], ["choir_vent", 8]]
const PLAIN := ["choir_loft", "choir_bridge", "choir_scene", "choir_sign"]   # (bare wood and iron, painted pictures, lettering)


func _run() -> void:
	await frames(5)
	_pieces()
	_sizes()
	_maps()
	await _creative()
	await start({"size": 40, "pieces": []})
	await _disguises()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func meshes(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false)


# What changed in `b` against `a`, the same piece without a color: [colors that did, those that didn't, is all else the same]
func between(a: Node, b: Node) -> Array:
	var ma := meshes(a)
	var mb := meshes(b)
	var changed := {}
	var stayed := {}
	var same := ma.size() == mb.size()
	for i in mini(ma.size(), mb.size()):
		same = same and ma[i].name == mb[i].name and ma[i].material_override == mb[i].material_override and ma[i].material_overlay == mb[i].material_overlay \
				and ma[i].cast_shadow == mb[i].cast_shadow and ma[i].get_meta_list() == mb[i].get_meta_list() and ma[i].transform == mb[i].transform
		if ma[i].mesh == mb[i].mesh:
			continue
		same = same and ma[i].mesh.get_surface_count() == mb[i].mesh.get_surface_count() and ma[i].mesh.get_aabb().is_equal_approx(mb[i].mesh.get_aabb())
		for s in ma[i].mesh.get_surface_count():
			var x: Array = ma[i].mesh.surface_get_arrays(s)
			var y: Array = mb[i].mesh.surface_get_arrays(s)
			for what in Mesh.ARRAY_MAX:
				if what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
					same = same and x[what] == y[what]
				elif what != Mesh.ARRAY_COLOR:
					same = same and (x[what] == null) == (y[what] == null)
			for v in x[Mesh.ARRAY_COLOR].size():
				var p: Color = x[Mesh.ARRAY_COLOR][v]
				var q: Color = y[Mesh.ARRAY_COLOR][v]
				same = same and p.a == q.a
				if p == q:
					stayed[p] = true
				else:
					changed[p] = q
	return [changed, stayed, same]


func gold(c: Color) -> bool:
	return c.r > c.g * 1.2 and c.g > c.b * 1.5 and c.r > 0.35


func _pieces() -> void:
	var with := 0
	for kind: String in Pieces.KINDS:
		for look in maxi(Pieces.looks(kind).size(), 1):
			var words: String = HB.color_label(kind, look)
			var a: Node3D = Pieces.make(kind, look)
			if words == "":
				Pieces.paint(a, kind, look, RED)
				var b: Node3D = Pieces.make(kind, look)
				check((kind in PLAIN or (kind == "choir_stair" and look == 2)) and meshes(a).map(func(m): return m.mesh) == meshes(b).map(func(m): return m.mesh), "%s %d: no color, and none does anything" % [kind, look])
				a.free()
				b.free()
				continue
			var r: Node3D = Pieces.make(kind, look)
			Pieces.paint(r, kind, look, RED)
			var again: Node3D = Pieces.make(kind, look)
			Pieces.paint(again, kind, look, RED)
			var d := between(a, r)
			with += 1
			if [kind, look] in HIGH:   # (nothing green on it as it comes: only where it stands higher)
				check(d[2] and d[0].is_empty(), "%s %d, %s: nothing to color as it comes" % [kind, look, words])
				for n: Node3D in [a, r, again]:
					n.scale = Vector3(1, 2.3, 1)
				d = between(a, r)
			check(d[2] and not d[0].is_empty() and not d[0].keys().any(func(c: Color) -> bool: return gold(c) and Colors.own(kind, look).g < 0.5), "%s %d, %s: %d colors of it change, nothing else and no gilding" % [kind, look, words, d[0].size()])
			check(meshes(r).map(func(m): return m.mesh) == meshes(again).map(func(m): return m.mesh), "...and two of one color share their meshes")
			var own: Node3D = Pieces.make(kind, look)
			own.scale = a.scale
			Pieces.paint(own, kind, look, Colors.own(kind, look))
			var most := 0.0
			var o := between(a, own)
			for c: Color in o[0]:
				var e: Color = o[0][c]
				most = maxf(most, maxf(absf(c.r - e.r), maxf(absf(c.g - e.g), absf(c.b - e.b))) if absf(c.r - Colors.own(kind, look).r) < 0.004 and absf(c.g - Colors.own(kind, look).g) < 0.004 and absf(c.b - Colors.own(kind, look).b) < 0.004 else 0.0)
			check(most < 0.012, "...the color its picker starts from is its own (%.3f off)" % most)
			for n in [a, r, again, own]:
				n.free()
	check(with == 62, "%d of them take a color" % with)
	for id: String in Colors.PROPS:
		var a: Node3D = PropLib.make_visual(id)
		var r: Node3D = PropLib.make_visual(PropLib.with_color(id, "#" + RED.to_html(false)))
		var d := between(a, r)
		check(d[2] and not d[0].is_empty() and not d[0].keys().any(gold) and d[1].keys().all(gold), "%s, %s: %d colors change, nothing else (%d of that cloth stay)" % [id, Colors.label(id), d[0].size(), d[1].size()])
		a.free()
		r.free()


# Made again at its size, first painted or first sized. And whatever comes with a size (velvet over a high doorway) has the color too.
func _sizes() -> void:
	for kind: String in Pieces.KINDS:
		for look in maxi(Pieces.looks(kind).size(), 1):
			if Colors.label(kind, look) == "":
				continue
			var left := {}
			for s: Vector3 in [Vector3.ONE, Vector3(1, 2.3, 1), Vector3(3, 1, 1), Vector3(2.5, 2.3, 1), Vector3(1.4, 0.6, 1.4)] if Pieces.fits(kind) else [Vector3.ONE]:
				var n: Node3D = Pieces.make(kind, look)
				n.scale = s
				Pieces.paint(n, kind, look, RED)
				for m in meshes(n):
					for i in m.mesh.get_surface_count():
						var cols = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
						for c: Color in cols if cols != null else []:
							for g: Color in [Colors.PEACOCK, Colors.DEEP, Colors.CLOTH, Colors.ORGAN, Color(0.055, 0.467, 0.49)]:
								if absf(c.r - g.r) < 0.004 and absf(c.g - g.g) < 0.004 and absf(c.b - g.b) < 0.004:
									left["%s at %s: %s" % [m.name, s, c.to_html(false)]] = true
				n.free()
			check(left.is_empty(), "%s %d: no peacock green left at any size (%s)" % [kind, look, left.keys()])
	for kind: String in Pieces.FITTED:
		var a: Node3D = Pieces.make(kind, 0)
		a.scale = Vector3(1.4, 1.1, 1.3)
		Pieces.paint(a, kind, 0, RED)
		var b: Node3D = Pieces.make(kind, 0)
		Pieces.paint(b, kind, 0, RED)
		b.scale = Vector3(1.4, 1.1, 1.3)
		var plain: Node3D = Pieces.make(kind, 0)
		plain.scale = Vector3(1.4, 1.1, 1.3)
		var d := between(plain, a)
		check(meshes(a).map(func(m): return m.mesh) == meshes(b).map(func(m): return m.mesh) and d[2] and not d[0].is_empty(), "%s keeps its color at another size" % kind)
		for n in [a, b, plain]:
			n.free()


func _maps() -> void:
	var bad := ["", "red", "#12", "#gggggg", "#ffffff; drop", "res://main.tscn", 5, 1.5, null, true, [1, 2], {"r": 1}, "#" + "f".repeat(5000)]
	for c in bad:
		var m: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "choir_seats", "pos": [0, 0, 0], "color": c}, {"type": "prop", "prop": "choir_chair", "pos": [2, 0, 0], "color": c}]})
		var kept: Array = m["pieces"].filter(func(p): return p["type"] in ["building", "prop"])
		check(kept.size() == 2 and not kept[0].has("color") and not kept[1].has("color") and PropLib.placed(kept[1]) == "choir_chair", "%s is no color: its own" % str(c).left(20))
	var ok: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "choir_wall", "look": 3, "pos": [0, 0, 0], "color": "#A01020ff", "size": [1.5, 1, 1]}, {"type": "building", "kind": "choir_loft", "pos": [0, 0, 5], "color": "#a01020"},
			{"type": "building", "kind": "choir_stair", "look": 2, "pos": [0, 0, 9], "color": "#a01020"}, {"type": "prop", "prop": "choir_chair", "pos": [2, 0, 0], "color": "#a01020", "scale": 1.5, "fixed": true}]})
	var p: Array = ok["pieces"]
	check(p[0]["color"] == "#a01020" and not p[1].has("color") and not p[2].has("color") and p[3]["color"] == "#a01020", "a color is kept where there is something to color")
	check(MapData.from_text(MapData.to_text(ok))["pieces"].map(func(q): return q.get("color", "")) == p.map(func(q): return q.get("color", "")), "...and by a map's file")
	check(PropLib.placed(p[3]).begins_with("choir_chair@") and PropLib.placed(p[3]).ends_with("^a01020!"), "a chair is a kind of its own: " + PropLib.placed(p[3]))
	check(PropLib.with_color("choir_chair", "#ffffff") == "choir_chair^ffffff", "white is a color too")
	var before: Dictionary = MapData.load_file("res://maps/choir_practice.json")
	check(before["pieces"].all(func(q): return not q.has("color") or q["type"] in ["block", "light"]), "the map Choir Practice has no colored piece")


func _creative() -> void:
	main.open_editor()
	await frames(5)
	var ed = main.editor
	ed.enter(MapData.clean({"name": "Colors", "pieces": []}))
	var a: int = ed.place("prop:choir_chair", Vector3(2, 0, 2))
	var b: int = ed.place("prop:choir_chair", Vector3(4, 0, 2))
	var c: int = ed.place("building:choir_seats", Vector3(0, 0, 6))
	var loft: int = ed.place("building:choir_loft", Vector3(0, 0, -9))
	var w: int = ed.place("building:choir_wall", Vector3(0, 0, 12))
	ed.placing = ""
	ed.select(a)
	check(ed._rows["color"].visible and ed._color_label.text == "Cushion color" and ed._color_pick.color.is_equal_approx(Colors.own("choir_chair")) and ed._color_own.disabled, "a gilt chair has a Color row: its cushion")
	ed.members = [b]
	ed._color_pick.color_changed.emit(RED)
	var hex := "#" + RED.to_html(false)
	check(ed.piece(a).get("color", "") == hex and ed.piece(b).get("color", "") == hex and not ed._color_own.disabled, "...it colors every chair selected")
	ed._color_own.pressed.emit()
	check(not ed.piece(a).has("color") and not ed.piece(b).has("color"), "...the x beside it puts back their own")
	ed.undo()
	check(ed.piece(a).get("color", "") == hex, "...and Ctrl+Z the color")
	ed.select(c)
	check(ed._rows["color"].visible and ed._color_label.text == "Seat color", "the theater seats have one")
	ed._color_pick.color_changed.emit(RED)
	ed.copy_selected()
	ed.paste() if ed.has_method("paste") else ed._key(_ctrl(KEY_V))
	ed._put_copy(Vector3(8, 0, 6))
	check(ed.selected != c and ed.piece(ed.selected).get("color", "") == hex, "...a copy has the color")
	ed.select(w)
	check(ed._color_label.text == "Velvet color", "a wall of the house: Velvet color")
	ed.set_value(w, "look", 3)
	check(ed._color_label.text == "Felt color", "...in the practice room's felt: Felt color")
	ed.select(loft)
	check(not ed._rows["color"].visible, "the organ loft, all bare wood, has none")
	_turned(ed, hex)
	ed.sleep()
	main.close_editor() if main.has_method("close_editor") else null
	await frames(3)


# Put down by a builder who looks at it from the north, and then colored: its front to him (piece_fronts.gd), a wall as walls always came. The
# copy is the same, and so is what everybody else's game makes of what is sent.
func _turned(ed, hex: String) -> void:
	ed.camera.position = Vector3(20, 3, 10)
	ed.camera.look_at(Vector3(20, 0, 20))
	for e: Array in [["prop:choir_chair", 180.0], ["prop:rocking_chair", 180.0], ["prop:med_throne", 180.0], ["building:choir_seats", 180.0], ["building:choir_stage", 180.0], ["building:choir_curtain", 180.0], ["building:choir_doors", 180.0], ["building:choir_wall", 0.0]]:
		ed._arm(e[0])
		var i: int = ed.place(e[0], Vector3(20, 0, 20))
		ed.placing = ""
		ed.set_value(i, "color", hex)
		var p: Dictionary = ed.piece(i)
		check(p.get("color", "") == hex and absf(angle_difference(MapData.rot_rad(p).y, deg_to_rad(e[1]))) < 0.001, "%s from the north: in its color, turned %d degrees" % [e[0], roundi(rad_to_deg(MapData.rot_rad(p).y))])
		ed.select(i)
		ed.copy_selected()
		ed._put_copy(Vector3(26, 0, 20))
		var q: Dictionary = ed.piece(ed.selected)
		check(ed.selected != i and q.get("color", "") == hex and q.get("rot", []) == p.get("rot", []), "...and its copy the same")
		var sent: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify({"pieces": [p]})))["pieces"].filter(func(x): return x["type"] == p["type"])[0]
		var there: Node3D = main._piece_node(sent, {}) if p["type"] == "building" else PropLib.make_visual(PropLib.placed(sent))
		var a := meshes(there).map(func(m): return m.mesh)
		var b := meshes(ed.nodes[i]).map(func(m): return m.mesh)
		check(sent.get("rot", []) == p.get("rot", []) and not a.is_empty() and a.all(func(m): return m in b), "...and so has everybody else it (%d meshes)" % a.size())
		there.free()


func _ctrl(k: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.ctrl_pressed = true
	ev.pressed = true
	return ev


# Everything that decides how it is drawn, part by part.
func looks(root_: Node3D) -> Array:
	var out := []
	for m: MeshInstance3D in meshes(root_):
		var at := Transform3D.IDENTITY
		var n: Node3D = m
		while n != root_:
			at = n.transform * at
			n = n.get_parent_node_3d()
		out.append([String(m.name), m.mesh, m.material_override, m.material_overlay, m.cast_shadow, m.visibility_range_end, m.visibility_range_begin, m.lod_bias, m.layers, m.transparency, m.visible, at])
	return out


func _disguises() -> void:
	for q in [2, 1, 0]:
		main.graphics.set_quality(q) if main.graphics.has_method("set_quality") else main.graphics.apply(q)
		await frames(2)
		for id: String in Colors.PROPS:
			var t: String = PropLib.placed({"type": "prop", "prop": id, "color": "#" + RED.to_html(false)})
			var r := real(t, Vector3(0, 0, -12))
			var b := bot(t, Vector3(0, 0, 0))
			await hide_as(t, Vector3(0, 0, 12))
			as_others_see()
			var want := looks(r.get_child(0))
			var other: Node3D = _other._visual
			check(want.size() > 0 and want == looks(b.visual) and want == looks(player._prop_visual()) and want == looks(other), "%s, graphics %d: a bot, a player and he on another screen are drawn as the real one" % [t, q])
			check(player.possessed_type == t and _other.form == t, "...of the same kind")
			await clear([r, b, player])
