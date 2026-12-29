# The coffee shop's, the market's, the carnival's things you can be and the cameras (coffee_props_kit.gd and its SETS), Dec 27: sizes, budgets,
# palette and pictures; every one moves on E and ends exactly as built (or stays as it was left); its sounds are there. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_shop_props.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Kit = preload("res://scripts/coffee_props_kit.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")
const SHOP := {"coffee_": "Coffee shop", "market_": "Market", "carnival_": "Carnival"}

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for set: String in Kit.SETS:
		var g: GDScript = Kit.SETS[set]
		if not SHOP.has(set):   # (Dec 28: the cameras, three in Decorations: tests/test_camera.gd; all that follows is asked of them as well)
			check(g.SPECS.keys().all(func(id: String) -> bool: return id.begins_with(set)), "%s: %d props" % [set, g.SPECS.size()])
			continue
		check(g.SPECS.size() >= 8 and g.SPECS.keys().all(func(id: String) -> bool: return id.begins_with(set)), "%s: %d props" % [SHOP[set], g.SPECS.size()])
		check(Cats.ORDER.has(SHOP[set]), "...a section of their own in Creative")
	for id: String in Kit.ids():
		_one(id)
		_moves(id)
		_sounds(id)
	await _pressed()
	_shaders()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# As it stands: what is hidden until E, and steam, is not part of it.
func _box(v: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or "fx_wisp" in mi.name:
			continue
		for p in mi.mesh.get_faces():
			var w := mi.global_transform * p
			box = AABB(w, Vector3.ZERO) if first else box.expand(w)
			first = false
	return box


func _one(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var tris := 0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			tris += mi.mesh.surface_get_array_index_len(s) / 3
	check(tris > 1000 and tris < 14000, "%s: %d triangles" % [id, tris])
	var box := _box(v)
	var want: Vector3 = Kit.SPECS[id][1]
	var round: bool = Kit.SPECS[id][3]
	var d := (box.size - want).abs()
	check(d[d.max_axis_index()] < (0.03 if round else 0.01) and absf(box.position.y) < 0.004, "...as big as declared, on the ground (%s)" % box)
	var mid := box.get_center()
	check(Vector2(mid.x, mid.z).length() < (0.03 if round else 0.006), "...in the middle")
	var set := id.left(id.find("_") + 1)
	check(Cats.cats(id) == Kit.SPECS[id][2] and (SHOP[set] in Cats.cats(id) if SHOP.has(set) else true) and Cats.cats(id).all(func(c: String) -> bool: return Cats.ORDER.has(c)) and PropLib.in_palette(id), "...in the palette: %s" % ", ".join(Cats.cats(id)))
	check(PropLib.TYPES[id]["label"] == Kit.SPECS[id][0] and Kit.ids().filter(func(o: String) -> bool: return Kit.SPECS[o][0] == Kit.SPECS[id][0]).size() == 1, "...called \"%s\"" % Kit.SPECS[id][0])
	check(ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % id), "...with a picture")
	check(PropAnims.can_animate(id) and PropAnims.verb(id) != "", "...E: %s" % PropAnims.verb(id))
	var shown: float = Targets.shows(PropLib.TYPES[id])
	check(shown >= 0.15 and not PropLib.is_small(id), "...and it can be seen and hit (%.2f m2)" % shown)
	v.free()


func _acts(v: Node3D) -> Dictionary:
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		c.set_meta("rest", c.transform)
		c.set_meta("shown", c.visible)
		acts[String(c.name).trim_prefix("Act_")] = c
	return acts


func _still(acts: Dictionary) -> bool:   # (as built, to the last bit, and its shaders' clocks stopped)
	for n: Node3D in acts.values():
		if n.transform != n.get_meta("rest") or n.visible != n.get_meta("shown"):
			return false
	for e: Array in (acts["Body"] as Node3D).get_meta("fx", {}).values():
		if (e[0] as ShaderMaterial).get_shader_parameter(e[1]) != e[2]:
			return false
	return true


func _moves(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var acts := _acts(v)
	var T := Kit.time(id)
	var stays := not Kit.toggles(id).is_empty()
	check(PropAnims.has_state(id) == stays and T >= 0.5 and T <= 5.0, "...it %s, %.1f s" % ["stays as it is left" if stays else "plays once", T])
	var moved := {}
	var low := 1.0
	var far := 0.0
	var sane := true
	for i in 121:
		if stays:
			Kit.toggle(id, acts, 1.0 - i / 120.0)
		else:
			Kit.pose(id, acts, T * i / 120.0)
		for n: String in acts:
			var nd: Node3D = acts[n]
			sane = sane and nd.transform.is_finite() and absf(nd.basis.determinant()) > 0.00001
			if nd.transform != nd.get_meta("rest") or nd.visible != nd.get_meta("shown"):
				moved[n] = true
			if nd.visible and n != "Body":
				far = maxf(far, (nd.transform.origin - (nd.get_meta("rest") as Transform3D).origin).length())
		low = minf(low, (acts["Body"] as Node3D).position.y - (acts["Body"].get_meta("rest") as Transform3D).origin.y)
	check(moved.size() >= 1 and sane, "...what moves: %s" % ", ".join(moved.keys()))
	check(low > -0.02 and far < 1.2, "...never into the ground, never far away (%.2f m)" % far)
	if stays:
		check(PropAnims.state_name(id, 0) == Kit.toggles(id)[0] and PropAnims.state_name(id, 1) == Kit.toggles(id)[1], "...called %s and %s" % Kit.toggles(id))
		check(not _still(acts), "...left, it is another")
		Kit.toggle(id, acts, 1.0)
	check(_still(acts), "...and ends exactly as built")
	Kit.pose(id, acts, 0.0) if not stays else Kit.toggle(id, acts, 1.0)
	check(_still(acts), "...as it is before the press")
	v.free()


func _sounds(id: String) -> void:
	var good := not Kit.sounds(id).is_empty()
	for s: Array in Kit.sounds(id):
		var w := Sounds.get_sound(s[1])
		if w == null or w.get_length() < 0.05 or float(s[0]) >= (1.0 if not Kit.toggles(id).is_empty() else Kit.time(id)) or float(s[2]) > -5.0:
			print("      %s" % [s])
			good = false
	check(good, "...it sounds: %s" % ", ".join(Kit.sounds(id).map(func(s: Array) -> String: return s[1])))


# (by the game's own clock: without a screen its frames go by far quicker than sixty a second)
func _secs(s: float) -> void:
	while s > 0.0:
		await process_frame
		s -= root.get_process_delta_time()


# Pressed for real, through the animator the players' presses go through; twice, the second time before it is done.
func _pressed() -> void:
	var all := []
	for id: String in Kit.ids():
		var v: Node3D = PropLib.make_visual(id)
		root.add_child(v)
		PropAnims.press(v, id, 1)
		all.append([id, v])
	await _secs(0.3)
	var on := all.filter(func(e: Array) -> bool:
		var a := {}
		for c: Node3D in (e[1] as Node3D).find_children("Act_*", "Node3D", true, false):
			a[String(c.name).trim_prefix("Act_")] = c
		return not a["Body"].has_meta("rest") or _still(a))
	check(on.is_empty(), "pressed, all %d of them move %s" % [all.size(), on.map(func(e: Array) -> String: return e[0])])
	for e: Array in all:
		PropAnims.press(e[1], e[0], 2)
	await _secs(float(Kit.TIME.values().max()) + 1.0)
	on = all.filter(func(e: Array) -> bool:
		var a := {}
		for c: Node3D in (e[1] as Node3D).find_children("Act_*", "Node3D", true, false):
			a[String(c.name).trim_prefix("Act_")] = c
		return not _still(a))
	check(on.is_empty(), "...and pressed again in the middle, every one comes to rest as built %s" % [on.map(func(e: Array) -> String: return e[0])])
	for e: Array in all:
		(e[1] as Node3D).free()


func _shaders() -> void:
	check(Kit.materials().size() == Kit.FX.size() + 1 and "coffee_props_kit.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd"), "their shaders are drawn once behind the menus")
	var code := FileAccess.get_file_as_string("res://scripts/coffee_props_shaders.gd")
	check(not "MODEL_MATRIX[3]" in code and not "CAMERA_POSITION_WORLD" in code and not "instance uniform" in code, "...and know neither where a prop stands nor who looks at it")
	check(not "rand" in FileAccess.get_file_as_string("res://scripts/coffee_props.gd"), "...the moves are the same every time")
