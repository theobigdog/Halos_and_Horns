# The gas grill, the park's trash can, the hanging beehive, the garbage can and the wheelie bin's colors (town_props.gd), Dec 25:
# budgets, sizes as declared, in the palette with a picture, E that ends as it began or stays as it was left, one placed in a state
# or a color the same as one pressed or copied, the old sizes and numbers kept, and Creative hanging the hive under what the
# mouse is on. Headless:
#   godot --headless -s res://tests/test_town.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Town = preload("res://scripts/town_props.gd")
const Shapes = preload("res://scripts/town_shapes.gd")
const TownSounds = preload("res://scripts/town_sounds.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")
const Editor = preload("res://scripts/editor.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in Town.SPECS:
		_one(id)
	for id: String in ["town_grill", "trash_can"]:
		_toggles(id)
	_toss()
	_hive()
	_can()
	_colors()
	_sounds()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _to(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != top:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


# Everything of it as it stands: meshes, materials, places, shown or not.
func _shown(n: Node3D) -> String:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var seen := true
		var c: Node = mi
		while c != n:
			seen = seen and (c as Node3D).visible
			c = c.get_parent()
		out.append("%d %d %s %s" % [mi.mesh.get_instance_id(), mi.material_override.get_instance_id(), seen, _to(mi, n)])
	return "\n".join(out)


func _one(id: String) -> void:
	var wrong := []
	var v: Node3D = PropLib.make_visual(id)
	var tris := 0
	var low := 9.0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var f := mi.mesh.get_faces()
		tris += f.size() / 3
		if mi.get_parent().visible:
			for p in f:
				low = minf(low, (_to(mi, v) * p).y)
	if tris >= 14000:
		wrong.append("%d triangles" % tris)
	if absf(low) > 0.004:
		wrong.append("stands at %.4f" % low)
	var is_ := Town.built_size(id)
	var says: Vector3 = Town.SPECS[id][1]
	if (is_ - says).length() > 0.012 or (PropLib.dims(id) - says).length() > 0.012:
		wrong.append("built %s, declared %s, its box %s" % [is_.snappedf(0.001), says, PropLib.dims(id)])
	if Targets.shows(PropLib.TYPES[id]) < 0.15 or PropLib.is_small(id):
		wrong.append("too small to hit")
	if not PropLib.in_palette(id) or Cats.cats(id).is_empty() or not (Town.SPECS[id][3] as Array).all(func(c): return c in Cats.cats(id)):
		wrong.append("palette %s" % [Cats.cats(id)])
	if not ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % id):
		wrong.append("no picture")
	if PropAnims.kind(id) != Town.act(id) or PropAnims.verb(id) == "":
		wrong.append("no E")
	v.free()
	check(wrong.is_empty(), "%s: %d triangles, %s %s" % [id, tris, is_.snappedf(0.01), wrong])


# Pressed, pressed back halfway, and one placed that way in Creative: the same thing on every screen.
func _toggles(id: String) -> void:
	var kind := Town.act(id)
	var a: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	var was := _shown(a)
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._toggle_at(0.5, 1.0, 0.0)
	var half := _shown(a)
	an._toggle_at(1.0, 1.0, 0.0)
	var after := _shown(a)
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	check(after != was and half != was and _shown(placed) == after, "%s: E changes it, and one placed %s is the very same (a disguise copied from it too)" % [id, PropAnims.state_name(id, 1)])
	PropAnims.press(a, id, 2)
	an._toggle_at(1.0, 0.0, 1.0)
	check(_shown(a) == was and kind in PropAnims.STATEFUL, "...and E again puts it back exactly")
	var plain: Dictionary = PropLib.TYPES[id]
	var other: Dictionary = PropLib.TYPES[PropLib.with_state(id, 1)]
	check(["hp", "speed", "mass", "shape", "size", "radius", "height"].all(func(q): return plain.get(q) == other.get(q)), "...with the same numbers and the same size either way")
	for way: bool in [true, false]:
		check(is_zero_approx(Town.ease_of(kind, way, 0.0)) and is_equal_approx(Town.ease_of(kind, way, 1.0), 1.0) and not Town.toggle_sounds(kind, way).is_empty(), "...it gets all the way there, and sounds (%s)" % ("back" if way else "out"))
	a.free()
	placed.free()


func _toss() -> void:
	var v: Node3D = Town.make("town_bin")
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		c.set_meta("rest", c.transform)
		c.set_meta("shown", c.visible)
		acts[String(c.name).trim_prefix("Act_")] = c
	var was := _shown(v)
	var high := 0.0
	var clear := 9.0
	for i in 171:
		Town.pose("town_bin", acts, 1.7 * i / 170.0)
		var p: Vector3 = (acts["Paper"] as Node3D).position
		if (acts["Paper"] as Node3D).visible:
			high = maxf(high, p.y)
			if p.y > 0.70 and p.y < 0.87:   # (going through the hole, 0.116 across its half; the ball is 0.058)
				clear = minf(clear, 0.116 - Vector2(p.x, p.z).length() - 0.058)
	check(_shown(v) == was and high > 1.2 and clear > 0.0, "the park bin's paper leaps %.2f m, misses the rim of the hole by %.3f, and it all ends as it was" % [high, clear])
	v.free()


func _hive() -> void:
	check(PropLib.TYPES.has("beehive") and PropLib.hangs("beehive_hanging") and not PropLib.hangs("beehive"), "the beehive on its stool is still there; the hanging one stays where it is hung")
	var a: Node3D = PropLib.make_visual("beehive_hanging")
	root.add_child(a)
	PropAnims.press(a, "beehive_hanging", 1)
	check(PropAnims.kind("beehive_hanging") == PropAnims.kind("beehive") and a.has_meta("hive_centre") and a.get_node("PropAnim")._p.size() > 0, "its bees swarm as the other's do")
	a.free()
	var ed: Node = Editor.new()
	var up: float = ed._from_top("beehive_hanging", 1.0, Vector3.DOWN)
	check(is_equal_approx(up, 0.73) and is_equal_approx(ed._from_top("beehive_hanging", 2.0, Vector3.DOWN), 1.46), "Creative hangs it by its stem under a branch or a ceiling, at any size")
	check(ed._from_top("beehive_hanging", 1.0, Vector3.UP) == 0.0 and ed._from_top("beehive", 1.0, Vector3.DOWN) == 0.0 and ed._from_top("", 1.0, Vector3.DOWN) == 0.0, "...and stands it on top of things like any other prop")
	ed.free()


func _can() -> void:
	var d: Dictionary = PropLib.TYPES["trash_can"]
	check(d["radius"] == 0.3 and d["height"] == 0.86 and d["hp"] == 90 and d["speed"] == 5.5 and d["mass"] == 1.4, "the garbage can kept its size and its numbers")
	var most := 0.0
	for i in 200:
		for j in 40:
			most = maxf(most, Shapes._dent(TAU * i / 200.0, 0.76 * j / 40.0))
	check(most > 0.03 and most < 0.06, "its dents go %.3f m in, never out" % most)


func _colors() -> void:
	var t := "wheelie_bin"
	check(PropLib.colourable(t) and PropLib.own_color(t) == Town.BIN_GREEN, "the wheelie bin takes a color, and starts from its own green")
	var blue := PropLib.with_color(t, "2a5fc0")
	var white := PropLib.with_color(t, "ffffff")
	check(blue != t and white != t and white != blue, "any color is a type of its own, white too")
	var seen := []
	for q: String in [t, blue, white]:
		var a: Node3D = PropLib.make_visual(q)
		var b: Node3D = PropLib.make_visual(q)
		check(_shown(a) == _shown(b), "...%s: the prop and a disguise as it are the same to the last material" % q)
		var paint: StandardMaterial3D = a.find_child("Paint0*", true, false).material_override
		seen.append(paint.albedo_color.to_html(false))
		a.free()
		b.free()
	check(seen[1] == "2a5fc0" and seen[2] == "ffffff" and seen[0] == Town.BIN_GREEN.to_html(false), "...painted %s" % [seen])
	check(PropLib.TYPES[blue]["hp"] == PropLib.TYPES[t]["hp"] and PropLib.TYPES[blue]["size"] == PropLib.TYPES[t]["size"], "...with the same numbers")


func _sounds() -> void:
	var asked := {}
	for kind: String in Town.TIME:
		for s: Array in Town.sounds(kind) + Town.toggle_sounds(kind, true) + Town.toggle_sounds(kind, false):
			asked[s[0 if s[0] is String else 1]] = true
	for h: String in Town.HUMS:
		asked[Town.HUMS[h][0]] = true
	check(asked.keys().all(func(s): return s in TownSounds.ALL) and TownSounds.ALL.all(func(s): return asked.has(s)), "every sound asked for is made, and none for nothing")
	for s: String in TownSounds.ALL:
		var w: AudioStreamWAV = Sounds.get_sound(s)
		var d := w.data
		var top := 0
		for i in range(0, d.size() - 1, 2):
			top = maxi(top, absi(d.decode_s16(i)))
		check(top > 8000 and top < 32700 and w.get_length() > 0.2 and (w.loop_mode != AudioStreamWAV.LOOP_DISABLED) == (s in TownSounds.LOOPED), "%s: %.2f s, peak %.2f%s" % [s, w.get_length(), top / 32768.0, ", round and round" if s in TownSounds.LOOPED else ""])
