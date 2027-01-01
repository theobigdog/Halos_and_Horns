# The things Ted asked for on Dec 20: the Gate to Hell, the contemporary and medieval wall sconces, the bookshelves and
# bookcases. Budgets, what you can walk through and stand behind, where they are listed, that a real one and a disguise
# are the same, and what E does. Headless:
#   godot --headless -s res://tests/test_new_props.gd
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _gate()
	_sconces()
	await _shelves()
	_tools()
	_anvil()
	_medieval()
	await _outhouse()
	_books()
	_choices()
	_torch()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# Menu choices that show: lettering readable on every paint, stickers on every stickered sign, and no list of choices
# for a piece that is built the same whichever is picked.
func _choices() -> void:
	var V = load("res://scripts/vehicles.gd")
	var Buses = load("res://scripts/school_buses.gd")
	var Signs = load("res://scripts/road_signs.gd")
	var Models = load("res://scripts/models.gd")
	check(is_equal_approx(V.contrast(Color.BLACK, Color.WHITE), 21.0) and absf(V.contrast(Color(0.85, 0.1, 0.1), Color(0.42, 0.27, 0.16)) - 1.64) < 0.01,
			"contrast is a matter of brightness: black on white 21, the ambulance's red on brown 1.6")
	var inks: Dictionary = V.INKS.duplicate()
	for theme: String in Buses.THEMES:
		inks[("city/car_bus_" + theme).trim_suffix("_")] = Buses.inks(theme)
	for what: String in inks:
		var lost := []
		for i in V.PAINTS.size():
			var paint: Color = V.PAINTS[i][1]
			V.RM.style = i + 1
			var reads: float = V.contrast(V.ink_on(paint, inks[what]), paint)
			if what == "city/car_police":   # (and on its white doors, in the paint or the second ink)
				reads = minf(reads, V.contrast(V.ink_on(inks[what][0], [paint, inks[what][1]]), inks[what][0]))
			if reads < 3.0:
				lost.append("%s %.2f" % [V.PAINTS[i][0], reads])
		V.RM.style = 0
		check(lost.is_empty() and V.ink_on(inks[what][0], inks[what]) == inks[what][0],
				"%s: lettering at 3:1 or better on every paint, and its own color as it comes %s" % [what, lost])
	var bare := []
	for kind: String in HB.SIGNS:
		if kind != "sign_speed" and (Signs.STICKERS.get(kind, []) as Array).size() < 2:
			bare.append(kind)
	check(bare.is_empty(), "every stickered road sign has its stickers %s" % [bare])
	check(Looks.names("palm").is_empty() and Looks.names("arborvitae").is_empty() and Looks.names("oak").size() == 8, "the evergreens offer no seasons")
	check(Models.styles("city/car_wreck_burnt").is_empty() and Models.styles("city/car_wreck_old").size() == 13, "the burnt wreck offers no paint")
	var MapData = load("res://scripts/map_data.gd")
	var saved: Array = MapData.clean({"pieces": [{"type": "model", "model": "city/car_wreck_burnt", "pos": [0, 0, 0], "style": 4},
			{"type": "building", "kind": "palm", "pos": [9, 0, 0], "look": 5}, {"type": "model", "model": "city/road_straight", "pos": [20, 0, 0], "look": 5}]})["pieces"]
	check(saved[0]["model"] == "city/car_wreck_burnt" and int(saved[1]["look"]) == 5 and int(saved[2]["look"]) == 5, "a map saved with one of those choices still loads")


# A capsule the size of an angel, anywhere in the gate's space: what it touches.
func _free(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.35
	c.height = 1.75
	q.shape = c
	q.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0))
	return root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Everything a prop shows: each mesh and exactly where it is.
func _shown(n: Node3D) -> String:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var p := mi.get_parent()
		var on := mi.visible
		while p != n:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
				on = on and (p as Node3D).visible
			p = p.get_parent()
		if on:
			out.append("%d %d %s" % [mi.mesh.get_instance_id(), mi.material_override.get_instance_id(), xf])
	return "\n".join(out)


func _shelves() -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var PropAnims = load("res://scripts/prop_anims.gd")
	var Shelves = load("res://scripts/bookshelves.gd")
	var Cats = load("res://scripts/palette_cats.gd")
	var Menus = load("res://scripts/creative_menus.gd")
	check(Shelves.TYPES.size() == 10, "five styles, a low one and a tall one each")
	for t: String in Shelves.TYPES:
		var a: Node3D = PropLib.make_visual(t)
		var b: Node3D = PropLib.make_visual(t)
		root.add_child(a)
		root.add_child(b)
		var tris := triangles(a)
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			var bb := mi.global_transform * mi.get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		var size: Vector3 = PropLib.dims(t)
		var fits := absf(box.size.x - size.x) < 0.012 and absf(box.size.y - size.y) < 0.012 and absf(box.size.z - size.z) < 0.012 \
				and absf(box.get_center().x) < 0.006 and absf(box.get_center().z) < 0.006 and absf(box.position.y) < 0.004
		check(tris < 14000 and fits, "%s: %d triangles, its collision box is its own size (%s, model %s at %s)" % [t, tris, size, box.size, box.position])
		check("Furniture" in Cats.cats(t) and Menus.family("prop:" + t) != "" and PropLib.in_palette(t), "%s is in Creative's Furniture, with its family" % t)
		var rest := _shown(a)
		check(rest == _shown(b), "%s: a real one and a disguise are the same" % t)
		PropAnims.press(a, t, 1)
		await create_timer(0.8).timeout
		var moved := _shown(a) != rest
		await create_timer(float(Shelves.ACT_TIME[PropAnims.kind(t)]) - 0.4).timeout
		check(PropAnims.verb(t) != "" and moved and _shown(a) == rest, "%s: E does something (%s), and every book goes back exactly" % [t, PropAnims.verb(t)])
		a.free()
		b.free()

# Forty tools (Dec 20: tool_props.gd): budgets, sizes, targets, the palette, hooks, and what E does.
func _medieval() -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var PropAnims = load("res://scripts/prop_anims.gd")
	var Medieval = load("res://scripts/medieval_props.gd")
	var Cats = load("res://scripts/palette_cats.gd")
	var Sounds = load("res://scripts/prop_anim_sounds.gd")
	var Targets = load("res://tools/prop_targets.gd")
	var heavy := []
	var off := []
	var small := []
	var unlisted := []
	var differ := []
	var still := []
	var astray := []
	var silent := []
	for t: String in Medieval.SPECS:
		var a: Node3D = PropLib.make_visual(t)
		var b: Node3D = PropLib.make_visual(t)
		root.add_child(a)
		root.add_child(b)
		if triangles(a) >= 14000:
			heavy.append("%s %d" % [t, triangles(a)])
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			for v in mi.mesh.get_faces():
				box = AABB(mi.global_transform * v, Vector3.ZERO) if first else box.expand(mi.global_transform * v)
				first = false
		var size: Vector3 = PropLib.dims(t)
		if absf(box.size.x - size.x) > 0.012 or absf(maxf(float(Medieval.TOP.get(t, box.size.y)), 0.08) - size.y) > 0.012 or absf(box.size.z - size.z) > 0.012 or absf(box.get_center().x) > 0.006 or absf(box.get_center().z) > 0.006 or absf(box.position.y) > 0.004:
			off.append("%s %s, box %s" % [t, box, size])
		if Targets.shows(PropLib.TYPES[t]) < 0.15 or PropLib.is_small(t):
			small.append("%s %.3f" % [t, Targets.shows(PropLib.TYPES[t])])
		var cats: Array = Cats.cats(t)
		if not PropLib.in_palette(t) or cats.size() != 2 or cats[0] != "Castle" or not Cats.ORDER.has(cats[1]):
			unlisted.append("%s %s" % [t, cats])
		var rest := _shown(a)
		if rest != _shown(b):
			differ.append(t)
		var kind: String = Medieval.act(t)
		if kind != "light":
			var T: float = Medieval.TIME[kind]
			PropAnims.press(a, t, 1)
			var acts: Dictionary = a.get_node("PropAnim")._p["acts"]
			Medieval.pose(t, acts, T * 0.31)
			if _shown(a) == rest or PropAnims.verb(t) == "":
				still.append(t)
			Medieval.pose(t, acts, T)
			if _shown(a) != rest:
				astray.append(t)
			for s: Array in Medieval.sounds(kind):
				if Sounds.get_sound(s[1]).get_length() < 0.02 or float(s[0]) >= T:
					silent.append("%s %s" % [t, s])
		a.free()
		b.free()
	check(Medieval.SPECS.size() == 20 and heavy.is_empty(), "twenty medieval props, each under 14,000 triangles %s" % [heavy])
	check(off.is_empty(), "...each its collision box's own size, centred, on the ground %s" % [off])
	check(small.is_empty(), "...and none near the size of the coin or the key (0.15 m2 or more to hit) %s" % [small])
	check(unlisted.is_empty(), "all in Creative's Castle and in one more section %s" % [unlisted])
	check(differ.is_empty(), "a real one and a disguise are the same %s" % [differ])
	check(still.is_empty() and astray.is_empty(), "E moves every one but the candle stand, and each ends exactly as it began %s %s" % [still, astray])
	check(silent.is_empty(), "every sound they make is there %s" % [silent])
	var stand: Node3D = PropLib.make_visual("med_candles")
	var lit: Array = stand.get_meta("flame_spots", [])
	check(lit.size() == 7 and lit.all(func(p: Vector3) -> bool: return p.y > 1.4 and p.y < PropLib.dims("med_candles").y + 0.05), "seven flames, one at each wick of the candle stand %s" % [lit])
	stand.free()


# The smith's anvil (Jan 1): each ring is a blow with the hammer's face, flat on the anvil like a gavel, not with its cheek.
func _anvil() -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var Tools = load("res://scripts/tool_props.gd")
	const TOP := 0.768   # (the anvil's own face)
	var a: Node3D = PropLib.make_visual("tool_anvil")
	root.add_child(a)
	var rest := _shown(a)
	load("res://scripts/prop_anims.gd").press(a, "tool_anvil", 1)
	var acts: Dictionary = a.get_node("PropAnim")._p["acts"]
	Tools.pose("tool_anvil", acts, 0.0)
	var head := PackedVector3Array()   # (the hammer's own: its striking face looks along +x, a third of the way down the haft's far end)
	var hammer: Node3D = acts["Hammer"]
	var back := hammer.global_transform.affine_inverse()
	for mi: MeshInstance3D in hammer.find_children("*", "MeshInstance3D", true, false):
		for v in mi.mesh.get_faces():
			head.append(back * mi.global_transform * v)
	var blows := []
	var flat := true
	for t: float in [0.45, 0.95, 1.3]:
		Tools.pose("tool_anvil", acts, t)
		var low := INF
		var face := Vector2(INF, -INF)   # (lowest and highest of the striking face)
		for v in head:
			var y := (hammer.global_transform * v).y
			low = minf(low, y)
			if v.x > 0.139:
				face = Vector2(minf(face.x, y), maxf(face.y, y))
		blows.append([t, snappedf(low - TOP, 0.001), snappedf(face.x - TOP, 0.001), snappedf(face.y - TOP, 0.001)])
		flat = flat and absf(face.x - TOP) < 0.006 and absf(face.y - TOP) < 0.012 and absf(low - TOP) < 0.006
	check(flat, "each ring of the anvil is a blow with the hammer's face, flat on it (when, and m over the anvil: its lowest, the face's lowest and highest) %s" % [blows])
	var deepest := INF
	for i in 201:
		Tools.pose("tool_anvil", acts, 0.01 * i)
		for v in head:
			var p: Vector3 = hammer.global_transform * v
			if absf(p.z) < 0.08 and p.x > -0.28 and p.x < 0.19:
				deepest = minf(deepest, p.y - TOP)
	check(deepest > -0.006, "...and it is never in the anvil on the way (%.3f m)" % deepest)
	Tools.pose("tool_anvil", acts, 2.0)
	check(_shown(a) == rest, "...and it lies as it lay when it is done")
	a.free()


# The outhouse (Dec 21): a prop a demon can be, and the same thing as a walk-in building; every look both (Dec 23).
func _outhouse() -> void:
	var OH = load("res://scripts/outhouse.gd")
	var Menus = load("res://scripts/creative_menus.gd")
	var labels := []
	var families := []
	for look in OH.PROPS.size():
		_outhouse_prop(look)
		labels.append(OH.PROPS[look][1])
		families.append(Menus.FAMILIES.get("prop:" + OH.PROPS[look][0], ""))
	check(OH.PROPS.size() == OH.LOOKS.size() and labels.all(func(l: String) -> bool: return labels.count(l) == 1) and labels[0] == "Outhouse"
			and families.all(func(f: String) -> bool: return f == "Outhouse"), "every look of the outhouse is a prop too, each with a name of its own, one card for all of them %s" % [labels])
	await _outhouse_walk_in()


func _outhouse_prop(look: int) -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var PropAnims = load("res://scripts/prop_anims.gd")
	var OH = load("res://scripts/outhouse.gd")
	var Cats = load("res://scripts/palette_cats.gd")
	var Sounds = load("res://scripts/prop_anim_sounds.gd")
	var t: String = OH.PROPS[look][0]
	var a: Node3D = PropLib.make_visual(t)
	var b: Node3D = PropLib.make_visual(t)
	root.add_child(a)
	root.add_child(b)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		for v in mi.mesh.get_faces():
			box = AABB(mi.global_transform * v, Vector3.ZERO) if first else box.expand(mi.global_transform * v)
			first = false
	var size: Vector3 = PropLib.dims(t)
	check(triangles(a) < 14000 and PropLib.in_palette(t) and Cats.cats(t) == ["Buildings"] and PropLib.label(t) == OH.PROPS[look][1] and OH.look_of(t) == look, "%s is a prop in Creative's Buildings, under 14,000 triangles (%d)" % [t, triangles(a)])
	check(box.size.distance_to(size) < 0.02 and absf(box.get_center().x) < 0.006 and absf(box.get_center().z) < 0.006 and absf(box.position.y) < 0.004, "...its collision box its own size, centred, on the ground %s %s" % [box, size])
	var rest := _shown(a)
	check(rest == _shown(b), "...a real one and a disguise are the same")
	var kind: String = PropAnims.kind(t)
	var T: float = OH.TIME[kind]
	PropAnims.press(a, t, 1)
	var acts: Dictionary = a.get_node("PropAnim")._p["acts"]
	var seen := []
	for f: float in [0.01, 0.31, 0.5]:
		OH.pose(t, acts, T * f)
		seen.append(acts["Head"].visible and acts["Demon"].visible)
	check(seen == [false, true, true] and PropAnims.verb(t) != "", "E: the door opens and the demon looks out %s" % [seen])
	OH.pose(t, acts, T)
	check(_shown(a) == rest and not acts["Head"].visible, "...and it ends exactly as it began, the demon gone, the door shut")
	var silent := []
	for s: Array in OH.sounds(kind):
		if Sounds.get_sound(s[1]).get_length() < 0.02 or float(s[0]) >= T:
			silent.append(s)
	check(silent.is_empty(), "...and every sound it makes is there %s" % [silent])
	a.free()
	b.free()


# the walk-in one: a doorway an angel fits through, a floor to stand on, solid walls
func _outhouse_walk_in() -> void:
	var OH = load("res://scripts/outhouse.gd")
	var HB = load("res://scripts/hollow_buildings.gd")
	var Data = load("res://scripts/map_data.gd")
	var ok := []
	for look in OH.LOOKS.size():
		var h: Node3D = HB.make("outhouse", look)
		root.add_child(h)
		h.position = Vector3(40 + look * 4, 0, 40)
		ok.append(h.find_children("*", "StaticBody3D", true, false).size() == 1 and triangles(h) < 40000)
		h.queue_free()
	check(ok.all(func(x: bool) -> bool: return x) and HB.KINDS.has("outhouse") and HB.size("outhouse").y > 2.5, "the walk-in outhouse: every look one solid body %s" % [ok])
	# what is solid is where it is drawn: rays in from all round stop at the drawn walls (give or take the flowers, and 18 cm
	# along a ray that grazes a roof), the doorway lets a person by
	await physics_frame
	await physics_frame
	var space := root.world_3d.direct_space_state
	for look in OH.LOOKS.size():
		var h: Node3D = HB.make("outhouse", look)
		root.add_child(h)
		h.position = Vector3(40 + look * 6, 0, 60)
		await physics_frame
		await physics_frame
		var tris := []
		for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			tris.append(mi.mesh.generate_triangle_mesh())
		var off := []
		for y: float in [0.3, 0.7, 1.2, 1.8, 2.3, 2.7, 3.1]:
			for i in 32:
				var d := Vector3(sin(TAU * (i + 0.5) / 32.0), 0, cos(TAU * (i + 0.5) / 32.0))
				var from := Vector3(0, y, 0) + d * 3.0
				if d.z > 0.0 and absf(d.x) < 0.75:   # (the doorway, and the open door before it)
					continue
				var seen := INF
				for t: TriangleMesh in tris:
					var hit := t.intersect_segment(from, d * 0.12 + Vector3(0, y, 0))
					if not hit.is_empty():
						seen = minf(seen, from.distance_to(hit["position"]))
				var q := space.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + from, h.position + d * 0.12 + Vector3(0, y, 0)))
				var felt: float = INF if q.is_empty() else (q["position"] as Vector3).distance_to(h.position + from)
				if (seen == INF) != (felt == INF) or (seen < INF and absf(seen - felt) > 0.18):
					off.append("%.1f up, %d deg: drawn %.2f solid %.2f" % [y, roundi(rad_to_deg(atan2(d.x, d.z))), seen, felt])
		check(off.is_empty(), "...%s: solid where it is drawn, all the way round %s" % [OH.LOOKS[look], off.slice(0, 6)])
		var man := CapsuleShape3D.new()
		man.radius = 0.4
		man.height = 1.8
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = man
		var stuck := []
		for z: float in [1.6, 1.3, 1.0, 0.7, 0.4, 0.2]:
			shape.transform = Transform3D(Basis(), h.position + Vector3(0.0, 0.9 + (0.14 if z < 1.0 else 0.2), z))
			if not space.intersect_shape(shape, 4).is_empty():
				stuck.append(z)
		check(stuck.is_empty(), "...and a person walks in at its door %s" % [stuck])
		# the place to hide in it, the same in every look: on the bench
		var pot := SphereShape3D.new()
		pot.radius = 0.2
		shape.shape = pot
		var sit := h.position + Vector3(0, OH.BIG["base"] + OH.BIG["seat"] + 0.23, -OH.BIG["d"] * 0.5 + 0.35)
		shape.transform = Transform3D(Basis(), sit)
		var free := space.intersect_shape(shape, 4).is_empty()
		shape.transform = Transform3D(Basis(), sit - Vector3(0, 0.1, 0))
		var seat := not space.intersect_shape(shape, 4).is_empty()
		var hidden := not space.intersect_ray(PhysicsRayQueryParameters3D.create(sit, sit + Vector3(3, 0, 0))).is_empty() \
				and not space.intersect_ray(PhysicsRayQueryParameters3D.create(sit, sit - Vector3(3, 0, 0))).is_empty() \
				and not space.intersect_ray(PhysicsRayQueryParameters3D.create(sit, sit - Vector3(0, 0, 3))).is_empty()
		check(free and seat and hidden, "...a pot-sized thing sits on its bench, walls on three sides of it %s" % [[free, seat, hidden]])
		h.queue_free()
		await physics_frame
	var saved := []
	for look in OH.LOOKS.size() + 1:
		var m: Dictionary = Data.clean({"pieces": [{"type": "building", "kind": "outhouse", "look": look, "pos": [0, 0, 0]}]})
		saved.append(int(m["pieces"][0]["look"]))
	check(saved == range(OH.LOOKS.size()) + [OH.LOOKS.size() - 1], "...and a saved map keeps its look %s" % [saved])
	# every look in one map, building and prop, saved to a file and loaded again
	var all := []
	for look in OH.LOOKS.size():
		all.append({"type": "building", "kind": "outhouse", "look": look, "pos": [look * 3 - 18, 0, 0]})
		all.append({"type": "prop", "prop": OH.PROPS[look][0], "pos": [look * 3 - 18, 0, 6]})
	var m2: Dictionary = Data.empty_map("Outhouses of every look")
	m2["pieces"] = all + m2["pieces"]   # (and the two spawns every map has)
	var file := "user://test_outhouse_looks.json"
	var wrote: bool = Data.save_file(m2, file)
	var back: Array = Data.load_file(file).get("pieces", [])
	DirAccess.remove_absolute(file)
	var lost := []
	for i in all.size():
		var got: Dictionary = back[i] if i < back.size() else {}
		if got.get("type") != all[i]["type"] or (int(got.get("look", -1)) != all[i]["look"] or got.get("kind") != "outhouse" if i % 2 == 0 else got.get("prop") != all[i]["prop"]):
			lost.append(all[i])
	check(wrote and back.size() == all.size() + 2 and lost.is_empty(), "...and all %d looks, building and prop, come back from a saved file %s" % [OH.LOOKS.size(), lost.slice(0, 3)])


# The row of books (Dec 21): whole books, and stretching an end leaves every book already there where it was.
func _books() -> void:
	var GB = load("res://scripts/ground_block.gd")
	var BR = load("res://scripts/book_row.gd")
	var look: int = GB.KINDS.keys().find("edge_books")
	var piece := func(x: float, run: float) -> Dictionary:
		return {"type": "ground", "look": look, "pos": [x, 0.9, 3.0], "size": [run, 0.28, 0.2], "rot": [0, 0, 0]}
	var ends := func(p: Dictionary) -> Array:   # each book's foot, in the world
		var bk := []
		var size: Vector3 = BR.fit(Vector3(p["size"][0], p["size"][1], p["size"][2]))
		var at: float = BR.start_of(Vector3(p["pos"][0], p["pos"][1], p["pos"][2]), Vector3.ZERO, size)
		for b in range(floori(at), floori(at + size.x) + 1):
			for u: Array in BR._block(b, size.y, size.z, true, Color.WHITE):
				if float(u[0]) >= at + 0.001 and float(u[1]) <= at + size.x - 0.001:
					for e: Array in u[2]:
						bk.append((e[0] as Transform3D).origin.snapped(Vector3.ONE * 0.0001))
		return bk
	var a: Array = ends.call(piece.call(0.0, 2.0))
	var b: Array = ends.call(piece.call(-0.25, 2.5))   # (its left end pulled out 50 cm)
	var c: Array = ends.call(piece.call(0.25, 2.5))    # (its right end)
	var lost := a.filter(func(p: Vector3) -> bool: return not b.has(p) and p.x > -0.85 or not c.has(p) and p.x < 0.85)
	check(a.size() > 20 and lost.is_empty(), "a row of books pulled out at either end: every book already in it stays where it was (%d books) %s" % [a.size(), lost])
	var n: Node3D = GB.from_piece(piece.call(0.0, 0.6))
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = mi.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	check(box.size.x <= 0.6 + 0.001 and box.size.x > 0.56 and box.position.y > -0.001 and box.end.y <= 0.281 and box.size.z <= 0.201, "...the books stay inside its box, standing on its floor %s" % [box])
	check(triangles(n) < 6000 and not GB.takes_bend("edge_books") and GB.label("edge_books") == "Row of books (stretchable)", "...0.6 m of books is %d triangles" % triangles(n))
	n.free()


func _tools() -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var PropAnims = load("res://scripts/prop_anims.gd")
	var Tools = load("res://scripts/tool_props.gd")
	var Cats = load("res://scripts/palette_cats.gd")
	var Menus = load("res://scripts/creative_menus.gd")
	var Hooks = load("res://scripts/hooks.gd")
	var Sounds = load("res://scripts/prop_anim_sounds.gd")
	var Targets = load("res://tools/prop_targets.gd")
	var heavy := []
	var off := []
	var small := []
	var unlisted := []
	var differ := []
	var still := []
	var astray := []
	var silent := []
	for t: String in Tools.SPECS:
		var a: Node3D = PropLib.make_visual(t)
		var b: Node3D = PropLib.make_visual(t)
		root.add_child(a)
		root.add_child(b)
		if triangles(a) >= 14000:
			heavy.append("%s %d" % [t, triangles(a)])
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			for v in mi.mesh.get_faces():
				box = AABB(mi.global_transform * v, Vector3.ZERO) if first else box.expand(mi.global_transform * v)
				first = false
		var size: Vector3 = PropLib.dims(t)
		if absf(box.size.x - size.x) > 0.012 or absf(maxf(box.size.y, 0.08) - size.y) > 0.012 or absf(box.size.z - size.z) > 0.012 or absf(box.get_center().x) > 0.006 or absf(box.get_center().z) > 0.006 or absf(box.position.y) > 0.004:
			off.append("%s %s, box %s" % [t, box, size])
		if Targets.shows(PropLib.TYPES[t]) < 0.15 or PropLib.is_small(t):
			small.append("%s %.3f" % [t, Targets.shows(PropLib.TYPES[t])])
		var cats: Array = Cats.cats(t)
		if not PropLib.in_palette(t) or not "Tools" in cats or ("Castle" in cats) != Tools.medieval(t) or cats.size() > 2:
			unlisted.append("%s %s" % [t, cats])
		var rest := _shown(a)
		if rest != _shown(b):
			differ.append(t)
		var kind: String = Tools.act(t)
		if kind != "":
			var T: float = Tools.TIME[kind]
			PropAnims.press(a, t, 1)
			var acts: Dictionary = a.get_node("PropAnim")._p["acts"]
			Tools.pose(t, acts, T * 0.31)
			if _shown(a) == rest or PropAnims.verb(t) == "":
				still.append(t)
			Tools.pose(t, acts, T)
			if _shown(a) != rest:
				astray.append(t)
			for s: Array in Tools.sounds(kind):
				if Sounds.get_sound(s[1]).get_length() < 0.02 or float(s[0]) >= T:
					silent.append("%s %s" % [t, s])
		a.free()
		b.free()
	check(Tools.SPECS.size() == 40 and heavy.is_empty(), "forty tools, each under 14,000 triangles %s" % [heavy])
	check(off.is_empty(), "...each its collision box's own size, centred, on the ground %s" % [off])
	check(small.is_empty(), "...and none near the size of the coin or the key (0.15 m2 or more to hit) %s" % [small])
	check(unlisted.is_empty(), "all in Creative's Tools, the medieval ones in Castle too %s" % [unlisted])
	check(differ.is_empty(), "a real one and a disguise are the same %s" % [differ])
	check(still.is_empty() and astray.is_empty() and Tools.act("tool_sawhorse") == "", "E moves every one but the sawhorse, and each ends exactly as it began %s %s" % [still, astray])
	check(silent.is_empty(), "every sound they make is there %s" % [silent])
	check(Menus.family("prop:tool_axe_felling") == "Axe" and Menus.family("prop:tool_hammer_smith") == "Hammer" and Menus.family("prop:tool_tongs_rack") == "Smith's tongs", "axes, hammers and tongs each fold into one row")
	# hung head up on a hook in the wall (its long side up, its face out), a long one counts as hung
	var hung := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
	var falls := []
	for t: String in ["tool_tongs", "tool_hammer_smith", "tool_axe_medieval", "tool_saw", "tool_pickaxe"]:
		var s: Vector3 = PropLib.dims(t)
		if not Hooks.holds([Hooks.SPOTS["hook_wall"][0]], Transform3D(hung, Vector3(0, 0.05 - s.x * 0.5 + 0.1, 0.0)), PropLib.half_width(t), PropLib.height(t)):
			falls.append(t)
	check(falls.is_empty(), "tongs, hammers and axes hang on a wall hook %s" % [falls])



func _sconces() -> void:
	var Menus = load("res://scripts/creative_menus.gd")
	var kinds := ["sconce_modern_updown", "sconce_modern_globes", "sconce_modern_shade", "sconce_medieval_torch", "sconce_medieval_candles", "sconce_medieval_mirror"]
	for kind: String in kinds:
		var n: Node3D = HB.make(kind, 0)
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if str(mi.name).begins_with("Flame"):
				continue
			box = mi.get_aabb() if first else box.merge(mi.get_aabb())
			first = false
		var lamp: OmniLight3D = n.find_child("Light", true, false)
		check(kind in HB.HOLY_LIGHTS and HB.KINDS[kind] == HB.HolyLights.KINDS[kind] and HB.scalable(kind) and Menus.family("building:" + kind) == "Wall sconce",
				"%s is a light like the heavenly and hellish sconces, beside them in Creative" % kind)
		check(lamp != null and lamp.light_energy > 0.5 and not lamp.shadow_enabled and box.position.z > -0.001 and box.position.y > -0.01 and triangles(n) < 6000,
				"%s: its back is flat on the wall, it gives light (%d triangles)" % [kind, triangles(n)])
		n.free()
	var fire = load("res://scripts/flame_fx.gd")
	check(HB.HolyLights.material("flame_fire") == fire.material("fire") and HB.HolyLights.material("flame_candle") == fire.material("candle"), "the medieval ones burn with the shared flame")


func _gate() -> void:
	check(HB.KINDS.has("hell_gate") and HB.KINDS.keys().find("hell_gate") > HB.KINDS.keys().find("hell_town_e"), "the Gate to Hell is listed, after every older kind")
	check(Looks.names("hell_gate").size() == 4 and Looks.names("hell_gate") != Looks.FALLBACK, "its four looks have names")
	check(HB.scalable("hell_gate") == HB.scalable("pearly_gates"), "it resizes exactly as the Pearly Gates do")
	var a := HB.size("hell_gate")
	var b := HB.size("pearly_gates")
	check(absf(a.x - b.x) < 1.5 and absf(a.y - b.y) < 0.8 and absf(a.z - b.z) < 1.5, "it is the Pearly Gates' size (%s, theirs %s)" % [a, b])
	for look in 4:
		var g: Node3D = HB.make("hell_gate", look)
		root.add_child(g)
		await physics_frame
		await physics_frame
		var t := triangles(g)
		check(t < 40000, "look %d: %d triangles" % [look, t])
		var way := true
		for i in 29:   # (up the causeway, through the gate and out behind it)
			way = way and _free(Vector3(0, 0.1, 4.8 - i * 0.28))
		check(way, "look %d: an angel walks straight through" % look)
		var desk := Transform3D(Basis(Vector3.UP, HB.HellGate.DESK_YAW), HB.HellGate.DESK)
		check(_free(desk * Vector3(0, 0.08, -0.12)) and _free(desk * Vector3(0, 0.08, -0.7)) and not _free(desk * Vector3(0, 0.08, 0.5)),
				"look %d: there is room behind the desk, and a desk" % look)
		var fine := true
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				fine = fine and (mi.material_override != null or mi.mesh.surface_get_material(i) != null)
		check(fine, "look %d: every part has its material" % look)
		g.free()
		await physics_frame


# The tiki torch (Dec 24): something to be, planted, that E or a power link lights and puts out like the other torches.
func _torch() -> void:
	var PropLib = load("res://scripts/prop_library.gd")
	var PropAnims = load("res://scripts/prop_anims.gd")
	var Cats = load("res://scripts/palette_cats.gd")
	const T := "tiki_torch"
	var d: Dictionary = PropLib.TYPES.get(T, {})
	var a: Node3D = PropLib.make_visual(T)
	var b: Node3D = PropLib.make_visual(T)
	get_root().add_child(a)
	get_root().add_child(b)
	var n := triangles(a)
	var box := AABB()
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.visible:
			box = mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.get_aabb())
	check(n > 3000 and n < 14000, "the tiki torch: %d triangles" % n)
	check(d.get("shape", "") == "cylinder" and absf(box.end.y - float(d["height"])) < 0.012 and absf(box.position.y) < 0.005 and maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)) < float(d["radius"]) + 0.005,
			"...stands on the ground, as high as its type says and no wider (%s)" % box)
	check(PropLib.is_fixed(T) and not PropLib.is_small(T) and PropLib.in_palette(T) and Cats.cats(T) == ["Lighting", "Plants/landscaping", "Decorations"], "...planted, and listed with the lights and the garden %s" % [Cats.cats(T)])
	var flame: MeshInstance3D = a.find_child("Flame", true, false)
	check(PropAnims.TABLE[T]["kind"] == PropAnims.TABLE["dungeon/torch_lit"]["kind"] and PropAnims.can_animate(T) and flame != null and not flame.visible and _shown(a) == _shown(b), "...out as it comes, a real one and a disguise the same")
	check((flame.material_override as ShaderMaterial).shader == load("res://scripts/flame_fx.gd").shader(), "...its fire is the game's own")
	PropAnims.press(a, T, 1)
	var lights := a.find_children("*", "OmniLight3D", true, false).filter(func(l: OmniLight3D) -> bool: return l.is_visible_in_tree())
	check(flame.visible and lights.size() == 1 and absf((lights[0] as Node3D).global_position.y - 1.84) < 0.1, "...E lights it: one flame, one light over the wick (%s)" % [lights.map(func(l: Node3D) -> Vector3: return l.global_position)])
	PropAnims.press(a, T, 2)
	check(not flame.visible and _shown(a) == _shown(b), "...and puts it out again, exactly as it was")
	a.free()
	b.free()
