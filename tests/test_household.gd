# The household and laundromat things (household_props.gd and its files, laundry_props.gd), Dec 27: sizes, budgets, palette; the closet that is
# caught with its doors open; the stack of clothes that gains garments as it is sized up; what E switches, quickly pressed and as a map starts
# it; what does its piece and comes back exactly to rest; two of a kind the very same at every moment (a disguise and a real one); the clock and
# nothing else in their materials; every sound there. Headless:
#   godot --headless -s res://tests/test_household.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const H = preload("res://scripts/household_props.gd")
const Look = preload("res://scripts/household_props_look.gd")
const Made = preload("res://scripts/household_props_sounds.gd")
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
	check(H.SPECS.size() == 21, "%d things for the house and the laundromat" % H.SPECS.size())
	for id: String in H.SPECS:
		_one(id)
		var kind := H.act(id)
		check(int(H.TOGGLES.has(kind)) + int(H.TWO_WAY.has(kind)) + int(H.TIME.has(kind) and not H.TOGGLES.has(kind)) == 1, "...E does one sort of thing (%s)" % kind)
		if H.TOGGLES.has(kind):
			_switched(id)
		elif H.TWO_WAY.has(kind):
			_two_ways(id)
		else:
			_played(id)
	_stack()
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


# All that can be seen of it: every part, its name, its shape, where it is, whether it is shown and what its material is told.
func _seen(v: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		var x = m.get_shader_parameter("on")
		out.append([str(mi.name), mi.mesh.get_instance_id(), _to(mi, v), m.shader.get_instance_id(), 0.0 if x == null else x, mi.is_visible_in_tree()])
	return out


func _on(v: Node3D) -> float:
	var most := 0.0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var x = (mi.material_override as ShaderMaterial).get_shader_parameter("on")
		most = maxf(most, 0.0 if x == null else x)
	return most


# [its box as it is seen, its triangles, its meshes' names]
func _built(v: Node3D) -> Array:
	var tris := 0
	var box := AABB()
	var names := []
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
		names.append(str(mi.name))
		if not (mi.get_parent() as Node3D).visible:
			continue
		for i in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var q := _to(mi, v) * p
				box = AABB(q, Vector3.ZERO) if box == AABB() else box.expand(q)
	return [box, tris, names]


func _one(id: String) -> void:
	var wrong := []
	var v: Node3D = PropLib.make_visual(id)
	var b := _built(v)
	var box: AABB = b[0]
	var names := {}
	for n: String in b[2]:
		names[n] = true
	if int(b[1]) >= 14000:
		wrong.append("too many triangles")
	if names.size() != b[2].size() or names.keys().any(func(n: String) -> bool: return n.begins_with("@")):
		wrong.append("a mesh without a name of its own %s" % [names.keys()])
	var says: Vector3 = H.SPECS[id][1]
	if (box.size - says).length() > (0.03 if id == H.STACK else 0.012) or absf(box.position.y) > 0.004 or absf(box.get_center().x) > 0.005 or absf(box.get_center().z) > 0.005:
		wrong.append("built %s round %s, declared %s" % [box.size.snappedf(0.001), box.get_center().snappedf(0.001), says])
	if (PropLib.dims(id) - says).length() > 0.001 or Targets.shows(PropLib.TYPES[id]) < 0.12 or PropLib.is_small(id):
		wrong.append("its box, or too small to hit (%.3f)" % Targets.shows(PropLib.TYPES[id]))
	if not PropLib.in_palette(id) or Cats.cats(id) != H.cats(id) or not ("Household" in Cats.cats(id) or "Laundromat" in Cats.cats(id)) or not Cats.ORDER.has("Household") or not Cats.ORDER.has("Laundromat"):
		wrong.append("palette %s" % [Cats.cats(id)])
	if PropAnims.verb(id) == "" or PropAnims.verb(id) != H.VERBS[H.act(id)]:
		wrong.append("what E says")
	v.free()
	check(wrong.is_empty(), "%s: %d triangles, %s %s" % [id, b[1], box.size.snappedf(0.001), wrong])


func _switched(id: String) -> void:
	var a: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	var off := _seen(a)
	check(_on(a) == 0.0 and PropAnims.state_count(id) == 2 and [PropAnims.state_name(id, 0), PropAnims.state_name(id, 1)] == H.TOGGLES[H.act(id)], "...comes %s; a map can start it either way" % PropAnims.state_name(id, 0))
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	var other: Node3D = PropLib.make_visual(id)      # (the one next to it, switched at the same time by somebody else)
	root.add_child(other)
	PropAnims.press(other, id, 1)
	var same := true
	for x: float in [0.0, 0.13, 0.3, 0.5, 0.61, 0.74, 0.9]:
		an._toggle_at(x, 1.0, 0.0)
		other.get_node("PropAnim")._toggle_at(x, 1.0, 0.0)
		same = same and _seen(a) == _seen(other)
	check(same, "...on its way: two of them the very same at every moment")
	an._toggle_at(1.0, 1.0, 0.0)
	var on := _seen(a)
	check(on != off, "...E: %s" % PropAnims.state_name(id, 1))
	PropAnims.press(a, id, 2)
	an._toggle_at(1.0, 0.0, 1.0)
	check(_seen(a) == off, "...E again: as it was")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	check(_seen(placed) == on, "...one a map starts that way, or a disguise of that, is the very same")
	var u := 1.0
	for n in range(3, 10):
		PropAnims.press(a, id, n)
		var to := 0.0 if n % 2 == 1 else 1.0
		an._toggle_at(0.4 if n < 9 else 1.0, u, to)
		u = an._p["open"]
	check(_seen(a) == on, "...pressed quickly it ends as the last press says")
	for v: Node3D in [a, other, placed]:
		v.free()


# The closet: its doors, its clothes and its gasp.
func _two_ways(id: String) -> void:
	var a: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	var shut := _seen(a)
	check(PropAnims.state_count(id) == 2 and [PropAnims.state_name(id, 0), PropAnims.state_name(id, 1)] == H.TWO_WAY[H.act(id)], "...comes shut; a map can start it open")
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._find_acts()
	var acts: Dictionary = an._p["acts"]
	var b: Node3D = PropLib.make_visual(id)
	root.add_child(b)
	PropAnims.press(b, id, 1)
	b.get_node("PropAnim")._find_acts()
	var twin: Dictionary = b.get_node("PropAnim")._p["acts"]
	var T: float = H.way_time("h_closet", true)
	var rest: Array = H.now(id, acts)
	var G: float = H.Closet.GASP
	var gaps := []
	var same := true
	for i in 161:
		var t := T * i / 160.0
		H.go(id, acts, true, t, rest)
		H.go(id, twin, true, t, rest)
		same = same and _seen(a) == _seen(b)
		if absf(t - G + 0.05) < T / 320.0 or i == 160:
			gaps.append(absf((acts["g3"] as Node3D).position.x - (acts["g4"] as Node3D).position.x))
	check(same, "...opening: two of them the very same at every moment")
	check(gaps.size() == 2 and gaps[0] > 0.35 and gaps[1] < 0.16, "...its clothes hang parted (%.2f m) until it gasps, then close together (%.2f m)" % gaps)
	var open := _seen(a)
	var there: Array = H.now(id, acts)
	for i in 41:
		H.go(id, acts, false, H.way_time("h_closet", false) * i / 40.0, there)
	check(_seen(a) == shut, "...E again: shut, and the clothes parted as they were")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	check(_seen(placed) == open, "...one a map starts open, or a disguise of that, is the very same")
	H.go(id, acts, true, 0.5, rest)      # (pressed again and again, from the middle of whatever it was doing)
	var step := 0.0
	for n in 6:
		var from: Array = H.now(id, acts)
		var was: Transform3D = (acts["doorL"] as Node3D).transform
		H.go(id, acts, n % 2 == 1, 0.0001, from)
		step = maxf(step, was.basis.x.angle_to((acts["doorL"] as Node3D).transform.basis.x))
		H.go(id, acts, n % 2 == 1, 0.3, from)
	check(step < 0.02, "...pressed quickly, its doors turn round where they are (%.3f)" % step)
	H.go(id, acts, true, T, H.now(id, acts))
	check(_seen(a) == open, "...and it ends as the last press says")
	var opening: Array = H.way_sounds("h_closet", true)
	check(opening.any(func(s: Array) -> bool: return s[1] == "h_gasp" and is_equal_approx(s[0], G)) and not H.way_sounds("h_closet", false).any(func(s: Array) -> bool: return s[1] == "h_gasp"), "...it gasps when it is opened, not when it is shut")
	for v: Node3D in [a, b, placed]:
		v.free()


func _played(id: String) -> void:
	var T: float = H.TIME[H.act(id)]
	var a: Node3D = PropLib.make_visual(id)
	var b: Node3D = PropLib.make_visual(id)
	var acts := []
	for v: Node3D in [a, b]:
		root.add_child(v)
	var rest := _seen(a)
	for v: Node3D in [a, b]:
		PropAnims.press(v, id, 1)
		var an: Node3D = v.get_node("PropAnim")
		an._find_acts()
		acts.append(an._p["acts"])
	var same := true
	var moved := 0
	var low := 0.0
	var last := []
	var jump := 0.0
	for i in 200:
		H.pose(id, acts[0], T * i / 200.0)
		H.pose(id, acts[1], T * i / 200.0)
		var s := _seen(a)
		same = same and s == _seen(b)
		moved += 1 if s != rest else 0
		for j in s.size():
			if s[j][5] and i > 0 and last[j][5]:
				jump = maxf(jump, ((s[j][2] as Transform3D).origin - (last[j][2] as Transform3D).origin).length())
		last = s
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and not str(mi.name).ends_with("_puff"):
				low = minf(low, (_to(mi, a) * mi.mesh.get_aabb()).position.y)
	H.pose(id, acts[0], T * 0.99999)
	var end := _seen(a)
	for j in end.size():
		if end[j][5] and rest[j][5]:
			jump = maxf(jump, ((end[j][2] as Transform3D).origin - (rest[j][2] as Transform3D).origin).length())
	check(same and moved > 100 and low > -0.09 and jump < 0.12, "...%.1f s of its piece, two of them the very same all through (%d of 200 looks unlike rest; no lower than %.3f; no jump over %.3f)" % [T, moved, low, jump])
	for t: float in [T, T + 1.0, 0.0]:
		H.pose(id, acts[0], T * 0.4)
		H.pose(id, acts[0], t)
		check(_seen(a) == rest, "...at %.1f s exactly at rest again" % t)
	check(not PropAnims.has_state(id) and PropAnims.state_count(id) == 1, "...nothing for a map to start it with")
	a.free()
	b.free()


# Sized up, the stack gets more clothes, not bigger ones.
func _stack() -> void:
	var was := 0
	var ok := true
	var said := []
	for s: float in [0.25, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0]:
		var id := PropLib.scaled(H.STACK, s)
		var v: Node3D = PropLib.make_visual(id)
		var b := _built(v)
		var box: AABB = b[0]
		var d := PropLib.dims(id)
		ok = ok and (box.size - d).length() < 0.035 and is_equal_approx(d.x, H.STACK_W) and is_equal_approx(d.z, H.STACK_D) and H.stack_count(s) > was and int(b[1]) < 14000 and absf(box.position.y) < 0.004
		was = H.stack_count(s)
		said.append("%d%%: %d, %.2f m" % [roundi(s * 100), was, box.size.y])
		v.free()
	check(ok, "a stack of clothes as wide at any size, with more or fewer in it (%s)" % ", ".join(said))
	var a := H.stack_size(1.0)
	check((PropLib.dims(H.STACK) - a).length() < 0.0001, "...at 100%% the size it is listed with")


func _pictures() -> void:
	check("household_props_look.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd") and Look.materials().size() >= 4, "%d materials drawn once behind the menus" % Look.materials().size())
	for m: ShaderMaterial in Look.materials():
		var code := m.shader.code
		var asks := ["MODEL_MATRIX", "CAMERA_POSITION_WORLD", "instance uniform", "NODE_POSITION", "INSTANCE_ID", "SCREEN_UV", "sampler2D"].filter(func(w: String) -> bool: return w in code)
		check(asks.is_empty() and code.count("void fragment()") == 1, "a surface asks for the clock at most, never where it stands %s" % [asks])
	for f: String in ["household_props", "household_props_kit", "household_props_shapes", "household_props_closet", "household_props_moves", "household_props_look", "laundry_props", "laundry_props_shapes"]:
		var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		var no := ["randf", "randi", "Particles", "get_nodes_in_group", "global_position", "global_transform"].filter(func(w: String) -> bool: return w in src)
		check(not src.is_empty() and no.is_empty(), "%s.gd: no chance, no particles, nobody looked for %s" % [f, no])


func _heard() -> void:
	var asked := {}
	for id: String in H.SPECS:
		var kind := H.act(id)
		var all: Array = H.way_sounds(kind, true) + H.way_sounds(kind, false)
		if H.TOGGLES.has(kind):
			all += H.toggle_sounds(kind, false) + H.toggle_sounds(kind, true)
		elif not H.TWO_WAY.has(kind):
			all += H.sounds(kind)
		check(not all.is_empty(), "%s is heard" % id)
		for s: Array in all:
			asked[s[1]] = true
			if float(s[2]) > (-4.0 if s[1] == "h_gasp" else -5.0 if s[1] in Sounds.FILES else -8.0):   # (how loud a recording is, is in its file)
				check(false, "%s plays at %.0f dB" % [s[1], s[2]])
	var spare := Made.ALL.filter(func(s: String) -> bool: return not asked.has(s))
	check(spare.is_empty(), "every sound made for them is somebody's %s" % [spare])
	for s: String in asked:
		var w := Sounds.get_sound(s)
		if w is AudioStreamWAV:
			var loud := 0
			for i in range(0, w.data.size() - 1, 2):
				loud = maxi(loud, absi(w.data.decode_s16(i)))
			check(w.get_length() > 0.04 and w.get_length() < 4.0 and loud > 1500 and loud < 32700, "sound %s: %.2f s, loudest %.2f" % [s, w.get_length(), loud / 32768.0])
		else:
			check(w != null and w.get_length() > 0.2, "sound %s: a file, %.2f s" % [s, w.get_length() if w != null else 0.0])
