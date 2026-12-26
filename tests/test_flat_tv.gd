# The flat screen TV on its foot and on a wall (flat_tv.gd, flat_tv_shows.gd), Dec 25: sizes, budgets, palette; on and off by E, by a
# button and as a map starts it, always with the program the map gave it; a disguise the very same as the real one; a glow that stays in
# front of it and is out when it is; its picture asks for nothing but the clock. Headless:
#   godot --headless -s res://tests/test_flat_tv.gd -- --port=7843
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const TV = preload("res://scripts/flat_tv.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const MapData = preload("res://scripts/map_data.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Targets = preload("res://tools/prop_targets.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in TV.SPECS:
		_one(id)
		_switched(id)
	_programs()
	_picture()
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


# [on (0..1), program, light: [shown, color, energy], every mesh and where it is]
func _seen(v: Node3D) -> Array:
	var m: ShaderMaterial = v.find_child("Act_Screen", true, false).material_override
	var l: SpotLight3D = v.find_child("Act_Glow", true, false)
	var on = m.get_shader_parameter("on")
	var pr = m.get_shader_parameter("program")
	var parts := []
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		parts.append([mi.mesh.get_instance_id(), _to(mi, v)])
	return [0.0 if on == null else on, (0 if pr == null else pr) if on else -1, [l.visible, l.light_color if l.visible else Color.BLACK, l.light_energy], m.shader.get_instance_id(), parts]


func _one(id: String) -> void:
	var wrong := []
	var v: Node3D = PropLib.make_visual(id)
	var tris := 0
	var box := AABB()
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
		var b := _to(mi, v) * mi.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	if tris >= 14000:
		wrong.append("too many triangles")
	var says: Vector3 = TV.SPECS[id][1]
	if (box.size - says).length() > 0.012 or absf(box.position.y) > 0.004 or absf(box.get_center().x) > 0.005 or absf(box.get_center().z) > 0.005:
		wrong.append("built %s round %s, declared %s" % [box.size.snappedf(0.001), box.get_center().snappedf(0.001), says])
	if (PropLib.dims(id) - says).length() > 0.001 or Targets.shows(PropLib.TYPES[id]) < 0.15 or PropLib.is_small(id):
		wrong.append("its box, or too small to hit")
	if not PropLib.in_palette(id) or Cats.cats(id) != TV.cats(id) or "Other" in Cats.cats(id) or Menus.family("prop:" + id) != "Flat screen TV":
		wrong.append("palette %s, %s" % [Cats.cats(id), Menus.family("prop:" + id)])
	if PropLib.hangs(id) != (id == "tv_flat_mounted"):
		wrong.append("hanging")
	v.free()
	check(wrong.is_empty(), "%s: %d triangles, %s %s" % [id, tris, box.size.snappedf(0.001), wrong])


func _switched(id: String) -> void:
	var a: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	var off := _seen(a)
	check(off[0] == 0.0 and not off[2][0] and off[2][2] == 0.0, "%s: comes dark, no light of it on the room" % id)
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._toggle_at(1.0, 1.0, 0.0)
	var on := _seen(a)
	check(on[0] == 1.0 and on[2][0] and on[2][2] > 0.3 and on[2][2] < 2.0, "...E: on, and it lights the room a little (%.2f)" % on[2][2])
	PropAnims.press(a, id, 2)
	an._toggle_at(1.0, 0.0, 1.0)
	check(_seen(a) == off, "...E again: as it was")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	check(_seen(placed) == on, "...one a map starts with on, or a disguise of that, is the very same")
	# quickly on, off, on
	var u := 1.0
	for n in range(3, 10):
		PropAnims.press(a, id, n)
		var to := 0.0 if n % 2 == 1 else 1.0
		an._toggle_at(0.4 if n < 9 else 1.0, u, to)
		u = an._p["open"]
	check(_seen(a) == on, "...pressed quickly it ends as the last press says")
	var l: SpotLight3D = placed.find_child("Act_Glow", true, false)
	var way := _to(l, placed).basis * Vector3.FORWARD
	check(way.z > 0.99 and l.spot_angle < 85.0 and l.spot_range <= 5.0 and not l.shadow_enabled, "...its light goes forward only: none through the wall behind it")
	a.free()
	placed.free()


# The state is the program and on or off in one; a press never changes the program.
func _programs() -> void:
	var id := "tv_flat_stand"
	check(PropAnims.state_count(id) == TV.PROGRAMS.size() * 2 and TV.LIGHT.size() == TV.PROGRAMS.size(), "%d ways to start it" % PropAnims.state_count(id))
	var names := {}
	for n in PropAnims.state_count(id):
		names[PropAnims.state_name(id, n)] = true
		var t := PropLib.with_state(id, n)
		var v: Node3D = PropLib.make_visual(t)
		root.add_child(v)
		var s := _seen(v)
		var ok: bool = s[0] == float(n % 2) and (s[1] == n / 2 or n % 2 == 0)
		for k in range(1, 5):   # (E, or its link's count: the game goes on counting from how it was placed)
			PropAnims.press(v, t, n + k)
			var an: Node3D = v.get_node("PropAnim")
			var to := 0.0 if (n + k) % 2 == 1 else 1.0
			an._toggle_at(1.0, 1.0 - to, to)
			s = _seen(v)
			ok = ok and s[0] == 1.0 - to and (s[1] == n / 2 or to == 1.0) and (to == 1.0 or s[2][1] == TV.LIGHT[n / 2])
		check(ok, "started \"%s\": it stays with that program through four presses" % PropAnims.state_name(id, n))
		v.free()
	check(names.size() == PropAnims.state_count(id), "each has a name of its own")
	var fixed: Node3D = PropLib.make_visual(PropLib.with_fixed(PropLib.with_state(id, 5), true))
	check(_seen(fixed)[1] == 2, "one fixed in place shows its own program too")
	fixed.free()
	for s: String in ["v_on", "v_off"]:
		var w: AudioStreamWAV = Sounds.get_sound(s)
		check(w.get_length() > 0.2 and w.get_length() < 1.0, "sound %s: %.2f s" % [s, w.get_length()])


func _picture() -> void:
	var code: String = TV.material().shader.code
	check(code.count("void fragment()") == 1 and not "PICTURE\n" in code and not "sampler2D" in code, "its picture is worked out, no files")
	var asks := ["MODEL_MATRIX", "CAMERA_POSITION_WORLD", "instance uniform", "NODE_POSITION"].filter(func(w): return w in code)
	check(asks.is_empty(), "it asks for the clock, never for where it stands: the real one and a disguise show the same moment %s" % [asks])
	check(TV.materials().size() == 1 and "flat_tv.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd"), "drawn once behind the menus")


# ---------------------------------------------------------------- in the game

func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _in_a_round() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(5)
	var map: Dictionary = MapData.clean({"pieces": [
		{"type": "prop", "prop": "tv_flat_stand", "pos": [2, 0, 4], "state": 3}, {"type": "prop", "prop": "tv_flat_mounted", "pos": [5, 1.2, 4], "power": 1, "state": 4},
		{"type": "prop", "prop": "tv_flat_stand", "pos": [8, 0, 4], "state": 99},
		{"type": "building", "kind": "power_plate_modern", "pos": [5, 0, 8], "power": 1}, {"type": "building", "kind": "power_button_modern", "pos": [8, 1.0, 8], "power": 1}], "time": "day"})
	var ps: Array = map["pieces"]
	check(int(ps[0].get("state", 0)) == 3 and int(ps[1].get("state", 0)) == 4 and int(ps[2].get("state", 0)) <= 7, "a map keeps how each starts, and nothing past the last (%s)" % [ps.map(func(p): return p.get("state"))])
	check(MapData.clean(MapData.from_text(MapData.to_text(map)))["pieces"].slice(0, 5) == ps.slice(0, 5), "...and saves and loads the same")
	main.load_map(map)
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var by := {}
	for i in main.props.size():
		var p = main.props[i]
		if is_instance_valid(p):
			by[roundi(p.global_position.x)] = p
	check(by.has(2) and by.has(5) and absf(by[5].global_position.y - 1.2) < 0.02, "the one on the wall stays up there")
	check(_seen(by[2])[0] == 1.0 and _seen(by[2])[1] == 1 and _seen(by[5])[0] == 0.0, "one starts on, one off")
	PowerLinks.host_fire(PowerLinks.all_triggers()[0])
	await frames(60)
	check(_seen(by[5])[0] == 1.0 and _seen(by[5])[1] == 2, "a link turns the one on the wall on, with its own program (%s)" % [_seen(by[5]).slice(0, 2)])
	PowerLinks.host_fire(PowerLinks.all_triggers()[1])
	await frames(60)
	check(_seen(by[5])[0] == 0.0 and not _seen(by[5])[2][0], "...and another in the link turns it off")
	# worn
	var player: Node3D = main.player
	var t := str(by[2].get_meta("prop_type"))
	player.become_possessed(t, Vector3(14, 0.05, 4), 0.0, -1)
	await frames(20)
	var mine: Node3D = player._prop_visual()
	check(_seen(mine).slice(0, 4) == _seen(by[2]).slice(0, 4), "worn, it is what the real one is: %s" % [_seen(mine).slice(0, 3)])
	player._anim_cd = 0.0
	check(player.try_animate(), "E, worn")
	await frames(60)
	check(_seen(mine)[0] == 0.0, "...off")
	player._anim_cd = 0.0
	player.try_animate()
	await frames(60)
	check(_seen(mine).slice(0, 4) == _seen(by[2]).slice(0, 4), "...and on again, the same program")
	main.queue_free()
	await frames(3)
