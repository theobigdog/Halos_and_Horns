# The propane tank as a prop (propane_prop.gd), Dec 27: size, budget, palette, picture; it stands lower than the grill it goes beside; the valve
# hisses, the tank hops up whichever way it lies, and a press ends exactly as built, twice alike. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_propane.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Tank = preload("res://scripts/propane_prop.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")
const ID := "propane_tank"

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _box(v: Node3D, hidden := false) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() and not hidden:
			continue
		for p in mi.mesh.get_faces():
			var w := mi.global_transform * p
			box = AABB(w, Vector3.ZERO) if first else box.expand(w)
			first = false
	return box


func _run() -> void:
	var v: Node3D = PropLib.make_visual(ID)
	root.add_child(v)
	var tris := 0
	var odd := 0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
		for n: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
			odd += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.05 else 1
		check(mi.mesh.get_surface_count() == 1 and mi.material_override == Tank.material(), "%s: one draw, in the tank's own material" % mi.name)
	var box := _box(v)
	var d := (box.size - (Tank.SPECS[ID][1] as Vector3)).abs()
	check(tris < 14000 and odd == 0, "%d triangles (%d bad normals)" % [tris, odd])
	check(d[d.max_axis_index()] < 0.004 and absf(box.position.y) < 0.002 and absf(box.get_center().x) < 0.002 and absf(box.get_center().z) < 0.002, "as big as declared, on the ground, in the middle (%s)" % box)
	var grill: Vector3 = PropLib.TYPES["town_grill"]["size"]
	check(box.size.y < grill.y * 0.5 and box.size.z < grill.z, "it fits beside the barbecue grill (%.2f of its %.2f m)" % [box.size.y, grill.y])
	check("Party" in Cats.cats(ID) and "Kitchen" in Cats.cats(ID) and PropLib.in_palette(ID), "in the palette, where the grill is")
	check(ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % ID), "with a picture")
	var shown: float = Targets.shows(PropLib.TYPES[ID])
	check(shown >= 0.15 and not PropLib.is_small(ID), "it can be seen and hit (%.2f m2)" % shown)
	check(PropAnims.can_animate(ID) and PropAnims.verb(ID) != "" and not PropAnims.has_state(ID) and not PropAnims.is_explosive(ID), "E: %s; no explosive" % PropAnims.verb(ID))
	check(Tank.materials().size() == 1 and "propane_prop.gd" in FileAccess.get_file_as_string("res://scripts/fx_warmup.gd"), "drawn once behind the menus")
	_press(v)
	var all_there := true
	for s: Array in Tank.sounds("g_hiss"):
		var snd: AudioStream = Sounds.get_sound(s[1])
		all_there = all_there and snd != null and snd.get_length() > 0.04 and float(s[0]) < float(Tank.TIME["g_hiss"])
	check(all_there and Tank.sounds("g_hiss").any(func(s: Array) -> bool: return s[1] == "foam_more"), "the creak, the hiss and the knocks are all there")
	v.free()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _press(v: Node3D) -> void:
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		c.set_meta("rest", c.transform)
		c.set_meta("shown", c.visible)
		acts[String(c.name).trim_prefix("Act_")] = c
	check(acts.has_all(["Body", "Wheel", "Gas0", "Gas1", "Gas2"]) and not acts["Gas0"].visible, "a body, a valve, three puffs of gas out of sight")
	var T: float = Tank.TIME["g_hiss"]
	for lies: Array in [["standing", Basis()], ["on its side", Basis(Vector3.RIGHT, PI * 0.5)], ["on its head", Basis(Vector3.RIGHT, PI)]]:
		v.basis = lies[1]
		Tank.pose(ID, acts, 0.0)
		var floor_y := _box(v).position.y
		var low := 9.0
		var high := -9.0
		var jump := 0.0
		var last := Vector3.INF
		var gas := 0
		for i in 151:
			Tank.pose(ID, acts, T * i / 150.0)
			var foot: float = _box_of(acts["Body"].get_child(0)).position.y - floor_y
			low = minf(low, foot)
			high = maxf(high, foot)
			var at: Vector3 = acts["Body"].global_position
			jump = maxf(jump, 0.0 if last == Vector3.INF else at.distance_to(last))
			last = at
			gas += 1 if acts["Gas0"].visible or acts["Gas1"].visible or acts["Gas2"].visible else 0
		check(high > 0.08 and high < 0.16 and low > -0.012, "%s: it hops %.0f cm up, never more than %.1f cm into the ground" % [lies[0], high * 100.0, -low * 100.0])
		check(jump < 0.03 and gas > 90, "...smoothly (%.1f cm in a sixtieth of a second at most), hissing for %d of 151 steps" % [jump * 100.0, gas])
	v.basis = Basis()
	Tank.pose(ID, acts, 1.0)
	var once: Transform3D = acts["Body"].transform
	Tank.pose(ID, acts, 1.7)
	Tank.pose(ID, acts, 1.0)
	check(once == acts["Body"].transform, "the same moment looks the same whoever asks")
	Tank.pose(ID, acts, T)
	check(acts.values().all(func(n: Node3D) -> bool: return n.transform == n.get_meta("rest") and n.visible == n.get_meta("shown")), "a press ends exactly as built")


func _box_of(mi: MeshInstance3D) -> AABB:
	var box := AABB()
	var first := true
	for p: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var w := mi.global_transform * p
		box = AABB(w, Vector3.ZERO) if first else box.expand(w)
		first = false
	return box
