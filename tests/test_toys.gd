# The toy chest and the toy train as props (toy_props.gd), Dec 27: sizes, budgets, palette and pictures; the lid stays as it is left and
# falls shut, the train ends where it began; every sound is there; the giants they are made from are untouched structures. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_toys.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Toys = preload("res://scripts/toy_props.gd")
const Giants = preload("res://scripts/day_care_pieces.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in Toys.SPECS:
		_one(id)
		_state(id) if PropAnims.has_state(id) else _roll(id)
	_sounds()
	for kind: String in ["dc_toy_chest", "dc_train"]:
		var g := Giants.make(kind)
		check(g.find_children("Act_*", "Node3D", true, false).is_empty() and not PropLib.TYPES.has(kind), "%s is the structure it was" % kind)
		g.free()
	check(Toys.materials().size() == 2 and "toy_props.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd"), "drawn once behind the menus")
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _box(v: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for p in mi.mesh.get_faces():
			var w := mi.global_transform * p
			box = AABB(w, Vector3.ZERO) if first else box.expand(w)
			first = false
	return box


func _fits(box: AABB, want: Vector3) -> bool:
	var d := (box.size - want).abs()
	return d[d.max_axis_index()] < 0.01 and absf(box.position.y) < 0.004 and absf(box.get_center().x) < 0.006 and absf(box.get_center().z) < 0.01


func _one(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var tris := 0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	var box := _box(v)
	check(tris < 14000, "%s: %d triangles" % [id, tris])
	check(_fits(box, Toys.SPECS[id][1]), "...as big as declared, on the ground, in the middle (%s)" % box)
	check("Playground" in Cats.cats(id) and PropLib.in_palette(id), "...in the palette")
	check(Menus.family("prop:" + id) == ("Toy chest" if "chest" in id else ""), "...with its family")
	check(ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % id), "...with a picture")
	check(PropAnims.can_animate(id) and PropAnims.verb(id) != "", "...E: %s" % PropAnims.verb(id))
	var shown: float = Targets.shows(PropLib.TYPES[id])
	check(shown >= 0.15 and not PropLib.is_small(id), "...and it can be seen and hit (%.2f m2)" % shown)
	v.free()


func _acts(v: Node3D) -> Dictionary:
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		c.set_meta("rest", c.transform)
		acts[String(c.name).trim_prefix("Act_")] = c
	return acts


func _state(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var acts := _acts(v)
	var was: Transform3D = acts["Lid"].transform
	Toys.toggle(id, acts, 0.0)
	check(acts["Lid"].basis.y.is_equal_approx(Vector3.UP), "%s: the lid goes straight up" % id)
	var good := true
	for i in 21:   # (the stays never let go of it)
		Toys.toggle(id, acts, i / 20.0)
		for s: float in [-1.0, 1.0]:
			var stay: Node3D = acts["StayL" if s < 0 else "StayR"]
			var long: float = Toys._foot(s).distance_to(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Toys._hinge()) * Toys._eye(s))
			good = good and (stay.transform * Vector3(0, long, 0)).distance_to(acts["Lid"].transform * Toys._eye(s)) < 0.001
	check(good and acts["Lid"].transform == was, "...its stays hold it all the way, and shut is as built")
	v.free()
	var open := PropLib.with_state(id, 1)
	v = PropLib.make_visual(open)
	root.add_child(v)
	PropAnims.set_state(v, open, 1)
	check(open == id + "#1" and _fits(_box(v), PropLib.TYPES[open]["size"]), "...one placed open has a solid as tall as its lid (%s)" % PropLib.TYPES[open]["size"])
	check(PropAnims.state_name(id, 0) == "shut" and PropAnims.state_name(id, 1) == "open", "...called shut and open")
	v.free()
	for up: bool in [true, false]:
		check(is_equal_approx(Toys.ease_of("n_lid", up, 0.0), 0.0) and absf(Toys.ease_of("n_lid", up, 1.0) - 1.0) < 0.001, "...it gets all the way %s" % ("down" if up else "up"))


func _roll(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var acts := _acts(v)
	var body: Node3D = acts["Body"]
	var home := body.position
	var far := 0.0
	var turned := 0.0
	for i in 61:
		Toys.pose(id, acts, float(Toys.TIME["n_roll"]) * i / 60.0)
		far = maxf(far, absf(body.position.z - home.z))
		turned = maxf(turned, acts["AxleF"].basis.get_euler().x)
	var ends := acts.values().all(func(n: Node3D) -> bool: return n.transform == n.get_meta("rest"))
	check(far > 0.05 and far <= Toys.WAY + 0.001 and absf(turned - Toys.WAY / 0.046) < 0.1, "%s: it rolls %.2f m, its wheels by as much" % [id, far])
	check(ends, "...and ends as it began")
	v.free()


func _sounds() -> void:
	for s: Array in Toys.sounds("n_roll") + Toys.toggle_sounds("n_lid", true) + Toys.toggle_sounds("n_lid", false):
		var w := Sounds.get_sound(s[1])
		check(w != null and w.get_length() > 0.1 and float(s[0]) < float(Toys.TIME["n_roll"]), "%s at %.2f" % [s[1], s[0]])
		check(w is AudioStreamOggVorbis and s[1].begins_with("n_"), "...a recording of its own")
	check(absf(Sounds.get_sound("n_wheels").get_length() - float(Toys.TIME["n_roll"])) < 0.05, "the wheels sound as long as the train rolls")
	check(Sounds.get_sound("n_creak").get_length() <= float(Toys.TIME["n_lid"]), "the creak is over when the lid stands open")
