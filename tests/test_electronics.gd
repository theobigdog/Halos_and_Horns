# The electronics (electronics_props.gd and its five files), Dec 26: sizes, budgets, palette; on and off by E, quickly pressed and as a
# map starts them, a disguise the very same as the real one at every moment; the three that do their piece and stop come back exactly to
# rest; their pictures and lights ask for nothing but the clock; every sound there and no louder than its neighbors. Headless:
#   godot --headless -s res://tests/test_electronics.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const E = preload("res://scripts/electronics_props.gd")
const Look = preload("res://scripts/electronics_look.gd")
const Made = preload("res://scripts/electronics_sounds.gd")
const Cats = preload("res://scripts/palette_cats.gd")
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
	check(E.SPECS.size() == 10, "%d electronics" % E.SPECS.size())
	for id: String in E.SPECS:
		_one(id)
		if E.TOGGLES.has(E.act(id)):
			_switched(id)
		else:
			_played(id)
	_pictures()
	_heard()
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


# All that can be seen of it: every part (its name, its shape, where it is, what its material is told) and its light on the room.
func _seen(v: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		var told := []
		for u: Dictionary in m.shader.get_shader_uniform_list():
			var x = m.get_shader_parameter(u["name"])
			if u["name"] in ["on", "beat", "call"]:
				x = 0.0 if x == null else x
			told.append(x)
		out.append([str(mi.name), mi.mesh.get_instance_id(), _to(mi, v), m.shader.get_instance_id(), told, mi.visible])
	for l: SpotLight3D in v.find_children("*", "SpotLight3D", true, false):
		out.append([l.visible, l.light_energy, l.light_color, _to(l, v)])
	return out


func _on(v: Node3D) -> float:
	var most := 0.0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var x = (mi.material_override as ShaderMaterial).get_shader_parameter("on")
		most = maxf(most, 0.0 if x == null else x)
	return most


func _one(id: String) -> void:
	var wrong := []
	var v: Node3D = PropLib.make_visual(id)
	var tris := 0
	var box := AABB()
	var names := {}
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
		names[str(mi.name)] = true
		for i in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var q := _to(mi, v) * p
				box = AABB(q, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(q)
	if tris >= 14000:
		wrong.append("too many triangles")
	if names.size() != v.find_children("*", "MeshInstance3D", true, false).size() or names.keys().any(func(n: String) -> bool: return n.begins_with("@")):
		wrong.append("a mesh without a name of its own %s" % [names.keys()])
	var says: Vector3 = E.SPECS[id][1]
	if (box.size - says).length() > 0.012 or absf(box.position.y) > 0.004 or absf(box.get_center().x) > 0.005 or absf(box.get_center().z) > 0.005:
		wrong.append("built %s round %s, declared %s" % [box.size.snappedf(0.001), box.get_center().snappedf(0.001), says])
	if (PropLib.dims(id) - says).length() > 0.001 or Targets.shows(PropLib.TYPES[id]) < 0.1 or PropLib.is_small(id):
		wrong.append("its box, or too small to hit (%.3f)" % Targets.shows(PropLib.TYPES[id]))
	if not PropLib.in_palette(id) or Cats.cats(id) != E.cats(id) or not "Electronics" in Cats.cats(id) or not Cats.ORDER.has("Electronics"):
		wrong.append("palette %s" % [Cats.cats(id)])
	if PropAnims.verb(id) == "" or PropAnims.verb(id) != E.VERBS[E.act(id)]:
		wrong.append("what E says")
	v.free()
	check(wrong.is_empty(), "%s: %d triangles, %s %s" % [id, tris, box.size.snappedf(0.001), wrong])


func _switched(id: String) -> void:
	var a: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	var off := _seen(a)
	check(_on(a) == 0.0 and PropAnims.state_count(id) == 2 and [PropAnims.state_name(id, 0), PropAnims.state_name(id, 1)] == ["off", "on"], "%s: comes dark; a map can start it on or off" % id)
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	var other: Node3D = PropLib.make_visual(id)      # (the one next to it, switched on at the same time by somebody else)
	root.add_child(other)
	PropAnims.press(other, id, 1)
	var same := true
	for x: float in [0.0, 0.13, 0.5, 0.61, 0.74, 0.9]:
		an._toggle_at(x, 1.0, 0.0)
		other.get_node("PropAnim")._toggle_at(x, 1.0, 0.0)
		same = same and _seen(a) == _seen(other)
	check(same, "...on its way on: two of them the very same at every moment")
	an._toggle_at(1.0, 1.0, 0.0)
	var on := _seen(a)
	check(_on(a) == 1.0, "...E: on")
	PropAnims.press(a, id, 2)
	an._toggle_at(1.0, 0.0, 1.0)
	check(_seen(a) == off, "...E again: as it was")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	check(_seen(placed) == on, "...one a map starts with on, or a disguise of that, is the very same")
	var u := 1.0
	for n in range(3, 10):
		PropAnims.press(a, id, n)
		var to := 0.0 if n % 2 == 1 else 1.0
		an._toggle_at(0.4 if n < 9 else 1.0, u, to)
		u = an._p["open"]
	check(_seen(a) == on, "...pressed quickly it ends as the last press says")
	for l: SpotLight3D in placed.find_children("*", "SpotLight3D", true, false):
		check((_to(l, placed).basis * Vector3.FORWARD).z > 0.85 and l.spot_angle < 85.0 and l.spot_range <= 5.0 and not l.shadow_enabled and l.light_energy < 1.0, "...its light goes forward only, and not far")
	for v: Node3D in [a, other, placed]:
		v.free()


func _played(id: String) -> void:
	var T: float = E.TIME[E.act(id)]
	var a: Node3D = PropLib.make_visual(id)
	var b: Node3D = PropLib.make_visual(id)
	var rest := _seen(a)
	var acts := []
	for v: Node3D in [a, b]:
		root.add_child(v)
		PropAnims.press(v, id, 1)
		var an: Node3D = v.get_node("PropAnim")
		an._find_acts()
		acts.append(an._p["acts"])
	var same := true
	var moved := 0
	var box := AABB(Vector3(-0.5, 0, -0.5) * E.SPECS[id][1], E.SPECS[id][1]).grow(0.012)
	var out_of_it := false
	for i in 200:
		E.pose(id, acts[0], T * i / 200.0)
		E.pose(id, acts[1], T * i / 200.0)
		var s := _seen(a)
		same = same and s == _seen(b)
		moved += 1 if s != rest else 0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			out_of_it = out_of_it or not box.encloses(_to(mi, a) * mi.mesh.get_aabb()) and str(mi.name).begins_with("Act_cone")
	check(same and moved > 120 and not out_of_it, "%s: %.1f s of its piece, two of them the very same all through (%d of 200 looks unlike rest)" % [id, T, moved])
	for t: float in [T, T + 1.0, 0.0]:
		E.pose(id, acts[0], T * 0.4)
		E.pose(id, acts[0], t)
		check(_seen(a) == rest, "...at %.1f s exactly at rest again" % t)
	check(not PropAnims.has_state(id) and PropAnims.state_count(id) == 1, "...nothing for a map to start it with")
	a.free()
	b.free()


func _pictures() -> void:
	check("electronics_look.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd") and Look.materials().size() >= 4, "%d materials drawn once behind the menus" % Look.materials().size())
	for m: ShaderMaterial in Look.materials():
		var code := m.shader.code
		var asks := ["MODEL_MATRIX", "CAMERA_POSITION_WORLD", "instance uniform", "NODE_POSITION", "INSTANCE_ID", "SCREEN_UV", "sampler2D", "GLYPHS", "T["].filter(func(w: String) -> bool: return w in code)
		check(asks.is_empty() and code.count("void fragment()") == 1, "a surface asks for the clock at most, never where it stands %s" % [asks])
	for f: String in ["props", "kit", "shapes", "shapes2", "look", "shows"]:
		var src := FileAccess.get_file_as_string("res://scripts/electronics_%s.gd" % f)
		var no := ["randf", "randi", "Particles", "get_nodes_in_group", "global_position"].filter(func(w: String) -> bool: return w in src)
		check(not src.is_empty() and no.is_empty(), "electronics_%s.gd: no chance, no particles, nobody looked for %s" % [f, no])


func _heard() -> void:
	var asked := []
	for id: String in E.SPECS:
		var kind := E.act(id)
		for s: Array in E.sounds(kind) + (E.toggle_sounds(kind, false) + E.toggle_sounds(kind, true) if E.TOGGLES.has(kind) else []):
			asked.append(s[1])
			check(float(s[2]) <= -8.0, "%s plays at %.0f dB" % [s[1], s[2]])
	asked.sort()
	var made := Made.ALL.duplicate()
	made.sort()
	check(asked == made, "every sound is somebody's, and there for whoever asks (%d)" % made.size())
	for s: String in Made.ALL:
		var w: AudioStreamWAV = Sounds.get_sound(s)
		var loud := 0
		for i in range(0, w.data.size() - 1, 200):
			loud = maxi(loud, absi(w.data.decode_s16(i)))
		check(w.get_length() > 0.3 and w.get_length() < 6.2 and loud > 1500, "sound %s: %.2f s" % [s, w.get_length()])
