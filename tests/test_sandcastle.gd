# The sandcastle that gives way and is built again (sandcastle.gd), Dec 25: as built it is what it always was; E and E again end where
# they should however fast; one placed as a heap, a disguise of it and one pressed by somebody we join are the very same; what one bumps
# into stays as it was while it is worn, knocked, shrunk or grown; nothing of it goes under the ground or flies off. Headless:
#   godot --headless -s res://tests/test_sandcastle.gd -- --port=7843
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Castle = preload("res://scripts/sandcastle.gd")
const Sandbox = preload("res://scripts/sandbox_props.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const MapData = preload("res://scripts/map_data.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Knock = preload("res://scripts/knock.gd")
const ID := Castle.ID

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_as_it_was()
	_there_and_back()
	_fast()
	_on_the_way()
	_from_below()
	_shader()
	await _in_a_round()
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


# What of it is to be seen: each shown mesh, where it is, and its material's numbers.
func _seen(v: Node3D) -> Array:
	var out := []
	for g: GeometryInstance3D in v.find_children("*", "GeometryInstance3D", true, false):
		var up := true
		var c: Node = g
		while c != v:
			up = up and (c as Node3D).visible
			c = c.get_parent()
		if not up:
			continue
		var m := g.material_override as ShaderMaterial
		var nums := []
		for n: String in ["fall", "up", "go"]:
			nums.append(m.get_shader_parameter(n) if m and "uniform float %s " % n in m.shader.code else null)
		var xf := _to(g, v)
		var lumps := []
		if g is MultiMeshInstance3D and g.multimesh:
			for i in g.multimesh.instance_count:
				lumps.append(g.multimesh.get_instance_transform(i))
		out.append([String(g.name), g.mesh.get_instance_id() if g is MeshInstance3D else 0, (m.shader if m else g.material_override).get_instance_id(), nums, xf, lumps])
	return out


func _acts(v: Node3D) -> Dictionary:
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		acts[String(c.name).trim_prefix("Act_")] = c
	return acts


func _as_it_was() -> void:
	var v: Node3D = PropLib.make_visual(ID)
	var tris := 0
	var shown := 0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	for e: Array in _seen(v):
		shown += (instance_from_id(e[1]) as Mesh).get_faces().size() / 3
	# (the same numbers as before it could crumble, v0.20.1, and the backs of its seven shells, Dec 26)
	check(shown == 2359 + 7 * 18 and _seen(v).size() == 5, "as built it is the castle it always was: %d triangles in %d meshes" % [shown, _seen(v).size()])
	check(tris < 14000, "%d triangles with all it can turn into" % tris)
	check(PropLib.TYPES[ID]["size"] == Vector3(0.6, 0.6, 0.6) and PropLib.TYPES[ID]["label"] == "Sandcastle", "its size and its name are the old ones")
	check(PropAnims.kind(ID) == "c_crumble" and PropAnims.has_state(ID) and PropAnims.state_count(ID) == 2 and PropAnims.verb(ID) != "" and PropAnims.state_name(ID, 0) != PropAnims.state_name(ID, 1),
			"E does something to it, and it stays that way: %s / %s" % [PropAnims.state_name(ID, 0), PropAnims.state_name(ID, 1)])
	v.free()


func _there_and_back() -> void:
	var a: Node3D = PropLib.make_visual(ID)
	root.add_child(a)
	var whole := _seen(a)
	PropAnims.press(a, ID, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._toggle_at(0.5, 1.0, 0.0)
	var half := _seen(a)
	an._toggle_at(1.0, 1.0, 0.0)
	var heap := _seen(a)
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(ID, 1))   # (Creative's, and a disguise copied from it)
	var joined: Node3D = PropLib.make_visual(ID)                          # (somebody else's, pressed before we came: remote_player.gd play_anim)
	root.add_child(placed)
	root.add_child(joined)
	PropAnims.set_state(joined, ID, 3)
	check(half != whole and heap != half and heap != whole, "E: whole, half way and a heap are three things")
	check(_seen(placed) == heap, "one placed as a heap is the very same heap")
	check(_seen(joined) == heap, "...and so is one that was pressed before we joined")
	PropAnims.press(a, ID, 2)
	an._toggle_at(1.0, 0.0, 1.0)
	check(_seen(a) == whole, "E again: the castle, to the last triangle")
	PropAnims.set_state(joined, ID, 4)
	check(_seen(joined) == whole, "...for who joins then too")
	var d: Dictionary = PropLib.TYPES[PropLib.with_state(ID, 1)]
	check(d["size"] == Castle.SHUT and ["hp", "speed", "mass", "shape"].all(func(q): return d.get(q) == PropLib.TYPES[ID].get(q)), "one placed as a heap is low (%s), with the same numbers" % [d["size"]])
	var small := PropLib.scaled(ID, 0.5)
	var big := PropLib.with_state(PropLib.scaled(ID, 3.0), 1)
	for t: String in [small, big]:
		var s: Node3D = PropLib.make_visual(t)
		root.add_child(s)
		PropAnims.press(s, t, PropLib.state_of(t) + 1)
		var sn: Node3D = s.get_node("PropAnim")
		var from: float = 0.0 if PropLib.state_of(t) == 1 else 1.0
		sn._toggle_at(1.0, from, 1.0 - from)
		check(is_equal_approx(sn._p["open"], 1.0 - from), "%s: works at that size (%s)" % [t, PropAnims.state_name(t, PropLib.state_of(t) + 1)])
		s.free()
	for v: Node3D in [a, placed, joined]:
		v.free()


# Pressed as fast as anybody can: it turns round where it is, never jumps, and ends as the count says.
func _fast() -> void:
	var a: Node3D = PropLib.make_visual(ID)
	root.add_child(a)
	var u := 1.0
	var jump := 0.0
	var wrong := []
	for n in range(1, 13):
		PropAnims.press(a, ID, n)
		var an: Node3D = a.get_node("PropAnim")
		var to := 0.0 if n % 2 == 1 else 1.0
		an._toggle_at(0.0, u, to)
		jump = maxf(jump, absf(float(an._p["open"]) - u))
		var cut := [0.9, 0.3, 0.55, 0.05, 0.7, 0.4, 0.2, 0.95, 0.5, 0.15, 0.6, 1.0][n - 1] as float
		an._toggle_at(cut, u, to)
		u = an._p["open"]
		var acts := _acts(a)
		if (acts["Stand"] as Node3D).visible == ((acts["Fall"] as Node3D).visible or (acts["Heap"] as Node3D).visible):
			wrong.append("press %d: the castle and its heap at once, or neither (%.2f)" % [n, u])
		if u > 0.0 and u < 1.0 and (acts["Glints"] as Node3D).visible != (to > u):
			wrong.append("press %d: glints the wrong way" % n)
	check(jump < 0.0001 and wrong.is_empty() and u == 1.0, "a dozen quick presses: no jumps (%.4f), and it stands at the end %s" % [jump, wrong])
	a.free()


# All the way down in small steps: nothing leaps, nothing under the ground, nothing far off, one heap in the end.
func _on_the_way() -> void:
	var v: Node3D = PropLib.make_visual(ID)
	root.add_child(v)
	var acts := _acts(v)
	var last := {}
	var leap := 0.0
	var low := 9.0
	var far := 0.0
	var high := 0.0
	var steps := 100
	for i in steps + 1:
		var t := i / float(steps)
		Castle.toggle(ID, acts, 1.0 - t)
		var now := {"flag": Castle.flag_at(t) * Vector3(0.05, 0.56, 0)}
		for k in 2:
			now["top%d" % k] = Castle.top_at(k, t).origin
			for p: Vector3 in Castle._made["top"].get_faces():
				low = minf(low, (Castle.top_at(k, t) * p).y if t >= 1.0 else 9.0)
		for k in Castle.CLODS:
			var c := Castle.clod_at(k, t)
			now[k] = c.origin
			far = maxf(far, Vector2(c.origin.x, c.origin.z).length())
			high = maxf(high, c.origin.y)
			if t > 0.0 and c.origin.y < 0.0:
				low = minf(low, c.origin.y)
		for k in last:
			leap = maxf(leap, (now[k] as Vector3).distance_to(last[k]))
		last = now
	check(leap < 0.035, "in a hundred steps nothing moves more than %.3f m at once" % leap)
	check(far < 0.45 and high < 0.5, "its clods stay by it (%.2f m out, %.2f up)" % [far, high])
	check(low > -0.03, "what lies there lies in the sand, not under the floor (%.3f)" % low)
	var foot := 0.0
	var rises := 0
	for i in 60:
		var a := TAU * i / 60.0
		foot = maxf(foot, Castle.heap_h(cos(a) * 0.40, sin(a) * 0.40))
		rises += int(Castle.heap_h(cos(a) * 0.12, sin(a) * 0.12) > 0.10)
	check(foot == 0.0 and rises == 60 and Castle.heap_h(0, 0) < 0.24, "the heap is a heap: high in its middle (%.2f m), nothing at 0.4 m" % Castle.heap_h(0, 0))
	for opening: bool in [true, false]:
		var x := 0.0
		for i in 51:
			var y := Castle.ease_of("c_crumble", opening, i / 50.0)
			x = -1.0 if y < x - 0.0001 else y
		check(is_equal_approx(x, 1.0) and Castle.ease_of("c_crumble", opening, 0.0) == 0.0, "its time runs from start to end")
		for s: Array in Castle.toggle_sounds("c_crumble", opening):
			var w: AudioStreamWAV = Sounds.get_sound(s[1])
			check(w.get_length() > 0.2 and float(s[0]) < 1.0, "sound %s: %.2f s" % [s[1], w.get_length()])
	v.free()


# Nothing to look through from any side, from below least of all (Dec 26: the heap had no underside): every edge of a solid has a
# face on both sides of it.
func _open_edges(tris: PackedVector3Array) -> int:
	var seen := {}
	for i in range(0, tris.size(), 3):
		for k in 3:
			var a := Vector3i((tris[i + k] * 20000.0).round())
			var b := Vector3i((tris[i + (k + 1) % 3] * 20000.0).round())
			if a != b:
				seen[[a, b]] = seen.get([a, b], 0) + 1
	var out := 0
	for e: Array in seen:
		if seen.get([e[1], e[0]], 0) != seen[e]:
			out += 1
	return out


func _from_below() -> void:
	if Castle._made.is_empty():
		Castle._make_all()
	for what: String in ["heap", "top", "clod"]:
		check(_open_edges((Castle._made[what] as Mesh).get_faces()) == 0, "the %s is closed all round (%d open edges)" % [what, _open_edges((Castle._made[what] as Mesh).get_faces())])
	# the castle as it gives way: part by part, as its shader moves them
	var a := (Castle._made["fall"] as Mesh).surface_get_arrays(0)
	var parts := {}
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var w: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		if not parts.has(int(w[i].x)):
			parts[int(w[i].x)] = PackedVector3Array()
		parts[int(w[i].x)].append(v[i])
	var open := []
	for id: int in parts:
		if id == 0 or id in [2, 3, 4, 5]:   # (the keep and the walls have hollows laid on them: flat pictures, no solids)
			var n := _open_edges(parts[id])
			if n > 0:
				open.append([id, n])
	check(open.is_empty(), "the foot and the towers that sink are closed all round %s" % [open])
	for what: String in ["shells", "strewn"]:
		var f := (Castle._made[what] as Mesh).get_faces()
		var both := Vector3.ZERO
		for i in range(0, f.size(), 3):
			both += (f[i + 1] - f[i]).cross(f[i + 2] - f[i])
		check(both.length() < 0.00002, "%s: as much shell seen from behind as from in front (%.6f)" % [what, both.length()])
	# nothing of it waits under the floor for its turn (the shells did)
	var v2: Node3D = PropLib.make_visual(ID)
	root.add_child(v2)
	var acts := _acts(v2)
	var low := 9.0
	for i in 21:
		Castle.toggle(ID, acts, 1.0 - i / 20.0)
		if (acts["Strewn"] as Node3D).visible:
			for p: Vector3 in (Castle._made["strewn"] as Mesh).get_faces():
				low = minf(low, ((acts["Strewn"] as Node3D).transform * p).y)
	check(low > -0.004, "the shells come up with the heap, not from under the floor (%.3f)" % low)
	v2.free()


# The sand's shader with a few lines put in: each place found, once, and the still castle's own untouched.
func _shader() -> void:
	var code := Castle._lf(Sandbox.SAND_SHADER)
	check(code.count(Castle._lf(Castle.STILL)) == 1 and code.count(Castle.FIRST) == 1 and code.count(Castle.LAST) == 1, "the sand's shader still has the places the falling castle's lines go in")
	var fall: String = (Castle.material("fall") as ShaderMaterial).shader.code
	check(fall.count("void vertex()") == 1 and "uniform float fall" in fall and "broken" in fall and "PLACE[10]" in fall, "...and they are in")
	for m: ShaderMaterial in Castle.materials():
		check(not "MODEL_MATRIX[3]" in m.shader.code and not "instance uniform" in m.shader.code, "a shader of its own asks neither where it stands nor for numbers of its instance")


# ---------------------------------------------------------------- in the game

func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _solid(b: Node) -> Array:
	var out := []
	for c in b.find_children("*", "CollisionShape3D", true, false):
		if c.shape is BoxShape3D:
			out.append([c.shape.size.snappedf(0.001), c.position.snappedf(0.001), c.disabled])
		else:
			out.append([c.shape.get_class(), c.position.snappedf(0.001), c.disabled])
	return out


func _in_a_round() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(5)
	var map: Dictionary = MapData.clean({"pieces": [
		{"type": "prop", "prop": ID, "pos": [2, 0, 4]}, {"type": "prop", "prop": ID, "pos": [5, 0, 4], "state": 1},
		{"type": "prop", "prop": ID, "pos": [8, 0, 4], "power": 1, "scale": 2.0},
		{"type": "building", "kind": "power_button_modern", "pos": [8, 1.0, 8], "power": 1}], "time": "day"})
	check(int(map["pieces"][1].get("state", 0)) == 1, "a map keeps the one that is a heap")
	main.load_map(map)
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var by := {}
	for i in main.props.size():
		var p = main.props[i]
		if is_instance_valid(p):
			by[roundi(p.global_position.x)] = i
	check(by.has(2) and by.has(5) and by.has(8), "three sandcastles on the map")
	# linked to a button: it gives way, and what one bumps into stays
	var third: Node3D = main.props[by[8]]
	var before := _solid(third)
	PowerLinks.host_fire(PowerLinks.all_triggers()[0])
	await frames(120)
	var an := third.find_child("PropAnim", true, false)
	check(an != null and an.presses == 1 and is_zero_approx(an._p["open"]) and _solid(third) == before, "a button lets it crumble; its solid is as it was")
	PowerLinks.host_fire(PowerLinks.all_triggers()[0])
	await frames(120)
	check(is_equal_approx(an._p["open"], 1.0) and _solid(third) == before, "...and builds it again")
	# worn: E, on the way, E; one neither sinks, rises nor sticks
	var player: Node3D = main.player
	player.become_possessed(ID, Vector3(14, 0.05, 4), 0.0, -1)
	await frames(30)
	var at: Vector3 = player.global_position
	var shape := _solid(player)
	var moved := 0.0
	for n in 5:
		player._anim_cd = 0.0
		check(player.try_animate(), "E, worn (%d)" % (n + 1))
		for i in [40, 100, 15, 30, 100][n]:
			await physics_frame
			moved = maxf(moved, player.global_position.distance_to(at))
	check(player.anim_presses == 5 and moved < 0.02 and _solid(player) == shape, "five presses, some half way: the demon hasn't moved (%.4f m) and is as big as it was" % moved)
	var worn: Node3D = player._prop_visual()
	check(is_zero_approx(worn.get_node("PropAnim")._p["open"]), "...and is a heap, as the count says")
	# knocked about: it stays a heap
	var second: Node3D = main.props[by[5]]
	var heap: Node3D = second.find_child("PropAnim", true, false)
	check(heap != null and is_zero_approx(heap._p["open"]), "the one placed as a heap starts as one")
	var solid := _solid(second)
	var from := second.global_position
	Knock.on(main, second, by[5]).hit(Vector3(3.0, 2.0, 0.5))
	await frames(200)
	check(second.global_position.distance_to(from) > 0.1 and absf(second.global_position.y) < 0.35 and is_zero_approx(heap._p["open"]) and _solid(second) == solid,
			"...knocked away it is still one, on the ground (from %s to %s)" % [from.snappedf(0.01), second.global_position.snappedf(0.01)])
	main.queue_free()
	await frames(3)
