# The clocks (clock_props.gd), Dec 26: sizes, budgets, palette and pictures; hands that tell the time by this computer's own clock, the
# same on a real one and on a disguise; E that strikes and ends as it began; every sound asked for made, and none for nothing. Headless:
#   godot --headless -s res://tests/test_clocks.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Clocks = preload("res://scripts/clock_props.gd")
const Hands = preload("res://scripts/clock_hands.gd")
const ClockSounds = preload("res://scripts/clock_sounds.gd")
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
	Hands.hold = 10.0 * 3600.0 + 9.0 * 60.0 + 30.5
	for id: String in Clocks.SPECS:
		_one(id)
	_time()
	_strike()
	_sounds()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _one(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var tris := 0
	var box := AABB()
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n: int = mi.mesh.surface_get_array_index_len(i)
			tris += (n if n > 0 else mi.mesh.surface_get_array_len(i)) / 3
		if not v.find_child("Hands", true, false).is_ancestor_of(mi):
			var b := mi.global_transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	var want: Vector3 = Clocks.SPECS[id][1]
	check(tris < 14000, "%s: %d triangles" % [id, tris])
	check((box.size - want).abs()[(box.size - want).abs().max_axis_index()] < 0.006, "%s: as big as declared, %s (%s)" % [id, want, box.size])
	check(absf(box.position.y) < 0.004 and absf(box.get_center().x) < 0.004 and absf(box.get_center().z) < 0.004, "...on the ground, in the middle")
	check(PropLib.hangs(id) == id.ends_with("_mounted"), "...%s" % ("stays where it is hung" if id.ends_with("_mounted") else "stands"))
	check("Furniture" in Cats.cats(id), "...in the palette")
	check(Menus.family("prop:" + id) == ("Wall clock" if id.ends_with("_mounted") else "Standing clock"), "...with its family")
	check(ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % id), "...with a picture")
	check(PropAnims.can_animate(id) and PropAnims.verb(id) != "" and not PropAnims.has_state(id), "...E: %s" % PropAnims.verb(id))
	v.free()


# Where a hand points, in degrees clockwise from the top.
func _points(v: Node3D, hand: String) -> float:
	var h: Node3D = v.find_child("Hands", true, false).get_node(hand)
	var up := h.global_transform.basis.y
	return fposmod(rad_to_deg(atan2(up.x, up.y)), 360.0)


func _time() -> void:
	for id: String in Clocks.SPECS:
		var ok := true
		var said := []
		for t: Array in [[10, 9], [3, 0], [18, 45], [0, 0]]:
			Hands.hold = t[0] * 3600.0 + t[1] * 60.0
			var v: Node3D = PropLib.make_visual(id)
			root.add_child(v)
			var hour := _points(v, "Hour")
			var due := fposmod((t[0] + t[1] / 60.0) * 30.0, 360.0)
			ok = ok and absf(angle_difference(deg_to_rad(hour), deg_to_rad(due))) < 0.01
			if v.find_child("Hands", true, false).has_node("Minute"):
				ok = ok and absf(angle_difference(deg_to_rad(_points(v, "Minute")), deg_to_rad(t[1] * 6.0))) < 0.01
			said.append("%d:%02d" % t)
			v.free()
		check(ok, "%s tells the time: %s" % [id, ", ".join(said)])
	Hands.hold = -1.0
	var here := Time.get_time_dict_from_system()
	var far := absf(Hands.now() - (here["hour"] * 3600.0 + here["minute"] * 60.0 + here["second"]))
	check(minf(far, 86400.0 - far) < 2.5, "the time is this computer's own (off by %.1f s)" % far)
	Hands.hold = 40000.3
	var a: Node3D = PropLib.make_visual("clock_grandfather")
	var b: Node3D = PropLib.make_visual("clock_grandfather@1.5")
	root.add_child(a)
	root.add_child(b)
	var same := true
	for n: String in ["Hour", "Minute", "Pendulum"]:
		same = same and a.find_child("Hands", true, false).get_node(n).basis.is_equal_approx(b.find_child("Hands", true, false).get_node(n).basis)
	check(same, "a real one and one of another size: the same time, and their pendulums swing together")
	a.free()
	b.free()


func _shown(v: Node3D) -> Array:
	var out := []
	for n: Node3D in v.find_children("*", "Node3D", true, false):
		out.append([str(n.name), n.transform, n.visible])
	return out


func _strike() -> void:
	Hands.hold = 40000.0
	for id: String in Clocks.SPECS:
		var v: Node3D = PropLib.make_visual(id)
		root.add_child(v)
		var acts := {}
		for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
			c.set_meta("rest", c.transform)
			acts[String(c.name).trim_prefix("Act_")] = c
		var was := _shown(v)
		var T: float = Clocks.TIME[Clocks.act(id)]
		var moved := false
		for i in 41:
			Clocks.pose(id, acts, T * i / 40.0)
			for h in v.find_children("Hands", "Node3D", true, false):
				h.show_time(Hands.now())
			moved = moved or (i > 0 and i < 40 and str(_shown(v)) != str(was))
		check(moved and str(_shown(v)) == str(was), "%s: E moves it, and it ends as it was" % id)
		v.free()
		var shown: float = Targets.shows(PropLib.TYPES[id])
		check(shown >= 0.12 and not PropLib.is_small(id), "...and it can be seen and hit (%.2f m2)" % shown)


func _sounds() -> void:
	var asked := {}
	for kind: String in Clocks.TIME:
		for s: Array in Clocks.sounds(kind):
			asked[s[1]] = true
			if float(s[0]) >= float(Clocks.TIME[kind]):
				check(false, "%s sounds after it is over" % s[1])
	check(asked.keys().all(func(s): return s in ClockSounds.ALL) and ClockSounds.ALL.all(func(s): return asked.has(s)), "every sound asked for is made, and none for nothing")
	for s: String in ClockSounds.ALL:
		var w: AudioStreamWAV = Sounds.get_sound(s)
		var top := 0
		for i in range(0, w.data.size() - 1, 2):
			top = maxi(top, absi(w.data.decode_s16(i)))
		check(top > 8000 and top < 32700 and w.get_length() > 0.2, "%s: %.2f s, peak %d" % [s, w.get_length(), top])
	check(Clocks.materials().size() == 2 and "clock_props.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd"), "drawn once behind the menus")
