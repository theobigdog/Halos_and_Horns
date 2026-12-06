# The armoury (armoury.gd): weapons, giant cutlery, firework rockets, the rebuilt rack, target and catapult stone.
#   godot --headless -s res://tests/test_armoury.gd
# Every piece builds, fits the size its prop is given, stays in the triangle budget and lands in the right
# palette section; and a rocket flown in a practice round bursts with its demon in it, unless the demon lets go.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Armoury = preload("res://scripts/armoury.gd")
const Models = preload("res://scripts/models.gd")
const Refined = preload("res://scripts/refined_models.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")
const MapFx = preload("res://scripts/map_fx.gd")

const PROP_TRIANGLES := 14000

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261129)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var b: AABB = Models._to_holder(mi, n) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _tris(n: Node3D) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for si in mi.mesh.get_surface_count():
			t += mi.mesh.surface_get_array_index_len(si) / 3
	return t


func in_round() -> bool:
	return main.state == main.State.HIDING or main.state == main.State.HUNTING


func _run() -> void:
	await frames(5)
	# ---- the props ----
	var names: Array = Armoury.SPECS.keys()
	check(names.size() >= 40 and names.all(func(nm): return PropLib.TYPES.has(nm)), "%d new props are props (weapons, cutlery, rockets)" % names.size())
	var too_big := []
	var loose := []
	var heavy := []
	var off := []
	var most := 0
	var heaviest := ""
	for nm: String in names + ["weaponrack_armed"]:
		var v: Node3D = PropLib.make_visual(nm)
		root.add_child(v)
		var box := _box(v)
		var d: Dictionary = PropLib.TYPES[nm]
		var want: Vector3 = (d["size"] if d["shape"] == "box" else Vector3(d["radius"] * 2.0, d["height"], d["radius"] * 2.0)) / PropLib.grown(nm)   # (a prop grown to a sensible size: its TYPES size is the grown one)
		if box.size.x > want.x + 0.012 or box.size.y > want.y + 0.012 or box.size.z > want.z + 0.012:
			too_big.append("%s %s > %s" % [nm, box.size.snapped(Vector3.ONE * 0.01), want])
		# (a flat thing's box is given a little height to stand in; nothing is much smaller than its box otherwise)
		if box.size.x < want.x - 0.06 or box.size.z < want.z - (0.2 if d["shape"] == "cylinder" else 0.06) or box.size.y < want.y - 0.07:
			loose.append("%s %s < %s" % [nm, box.size.snapped(Vector3.ONE * 0.01), want])
		if absf(box.position.y) > 0.01 or absf(box.get_center().x) > 0.02 or absf(box.get_center().z) > 0.02:
			off.append(nm)
		var t := _tris(v)
		if t > most:
			most = t
			heaviest = nm
		if t > PROP_TRIANGLES or t == 0:
			heavy.append(nm)
		v.free()
	check(too_big.is_empty(), "each fits inside the box it bumps with %s" % [too_big])
	check(loose.is_empty(), "...and fills it %s" % [loose])
	check(off.is_empty(), "...stands on the ground, centred %s" % [off])
	check(heavy.is_empty(), "...and is under %d triangles (the heaviest: %s, %d) %s" % [PROP_TRIANGLES, heaviest, most, heavy])
	var wrong_cat := []
	for nm: String in names:
		var want_cat := "Weapons" if nm.begins_with("weapon_") else ("Kitchen" if nm.begins_with("cutlery_") else "Explosives")
		if not want_cat in PaletteCats.cats(nm) or PropLib.category(nm) != want_cat:
			wrong_cat.append(nm)
	check(wrong_cat.is_empty(), "weapons are listed under Weapons, cutlery under Kitchen, rockets under Explosives %s" % [wrong_cat])
	check(names.filter(func(nm): return nm.begins_with("weapon_")).size() >= 20 and names.filter(func(nm): return nm.begins_with("cutlery_")).size() >= 4,
			"swords, axes, a longbow, a spear, a lance, a poleaxe... and giant cutlery")

	# ---- the rebuilt rack, target and catapult stone ----
	for id: String in Armoury.BUILDERS:
		var n: Node3D = Models.instance(id)
		root.add_child(n)
		var box := _box(n)
		var want := Models.size(id)
		check(Refined.has(id) and (box.size - want).abs().length() < 0.06 and _tris(n) < PROP_TRIANGLES,
				"%s is built here, the size the catalog says (%s, %d triangles)" % [id.get_slice("/", 1), box.size.snapped(Vector3.ONE * 0.01), _tris(n)])
		n.free()
	check(PropLib.TYPES["medieval/projectile_catapult"].get("round", false) and Models.label("medieval/projectile_catapult") == "Catapult stone", "the catapult's shot is a stone that rolls")

	# ---- rockets ----
	var rockets: Array = Armoury.ROCKETS.keys()
	var rockets_ok := true
	for r: String in rockets:
		if not (PropAnims.is_rocket(r) and PropAnims.can_animate(r) and Armoury.ROCKET_SPECS.has(r) and int(Armoury.ROCKETS[r]["pattern"]) < MapFx.PATTERNS.size()):
			rockets_ok = false
	check(rockets.size() >= 10 and rockets_ok, "%d rockets, every one set off with E, each with its own burst" % rockets.size())
	var patterns := {}
	for r: String in rockets:
		patterns[Armoury.ROCKETS[r]["pattern"]] = true
	check(patterns.size() == rockets.size(), "...no two the same pattern (%d)" % patterns.size())
	# ---- the second pass: the showstopper's sparkle, the new weapons, the materials ----
	check(MapFx.PATTERNS.size() >= 13 and int(Armoury.ROCKETS["rocket_sparkler"]["pattern"]) == MapFx.PATTERNS.find("crossette"), "the showstopper bursts as a crossette, a pattern of its own")
	var sparkly := true
	var no_particles := true
	for _copy in 2:   # (a real one and a disguise are both made this way: they must match)
		var sv: Node3D = PropLib.make_visual("rocket_sparkler")
		root.add_child(sv)
		var sp := sv.find_child("Sparkle", true, false)
		if not (sp is MultiMeshInstance3D and (sp as MultiMeshInstance3D).multimesh.instance_count >= 10 and (sp as MultiMeshInstance3D).material_override is ShaderMaterial):
			sparkly = false
		if not sv.find_children("*", "CPUParticles3D", true, false).is_empty() or not sv.find_children("*", "GPUParticles3D", true, false).is_empty():
			no_particles = false
		sv.free()
	check(sparkly, "the showstopper rocket sparkles (one shader-moved MultiMesh on the prop itself, on every copy)")
	check(no_particles, "...with no particle system in it")
	var plain: Node3D = PropLib.make_visual("rocket_classic")
	check(plain.find_child("Sparkle", true, false) == null, "...and it is the only rocket that does")
	plain.free()
	check(["weapon_flail_triple", "weapon_angel_sword", "weapon_angel_spear", "weapon_pitchfork"].all(func(nm): return PropLib.TYPES.has(nm) and PropLib.category(nm) == "Weapons"),
			"a three-headed flail, and an angel's sword and spear to go with the demon's pitchfork")
	var as_v: Node3D = PropLib.make_visual("weapon_angel_sword")
	var blade := as_v.find_child("m_polish", true, false) as MeshInstance3D
	var aura := as_v.find_child("m_aura", true, false) as MeshInstance3D
	check(blade != null and blade.material_override is ShaderMaterial and aura != null and aura.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and as_v.find_child("m_holy", true, false) != null, "the seraph's sword has a ground steel blade, a glowing inscription and its own light")
	var ax_v: Node3D = PropLib.make_visual("weapon_axe")
	var ax_blade := ax_v.find_child("m_polish", true, false) as MeshInstance3D
	check(ax_blade != null and ax_blade.material_override == blade.material_override and (ax_v.find_child("m_haft", true, false) as MeshInstance3D).material_override is ShaderMaterial,
			"every blade shares one steel material; hafts have their grain running along them")
	as_v.free()
	ax_v.free()
	var papers := {}
	for r: String in rockets:
		var pv: Node3D = PropLib.make_visual(r)
		var wrap := pv.find_child("m_paper_" + r, true, false) as MeshInstance3D
		if wrap != null and wrap.material_override is ShaderMaterial:
			papers[int((wrap.material_override as ShaderMaterial).get_shader_parameter("pat"))] = true
		pv.free()
	check(papers.size() == rockets.size(), "every rocket's wrapper is printed in a pattern of its own (%d)" % papers.size())
	var rv: Node3D = PropLib.make_visual("rocket_classic")
	root.add_child(rv)
	PropAnims.press(rv, "rocket_classic", 1)
	await frames(2)
	var jet = rv.get_node("PropAnim")._p.get("jet")
	check(jet is Node3D and (jet as Node3D).position.y < 0.2 and (jet as Node3D).get_child_count() >= 4, "a rocket set off burns from its tail")
	rv.free()

	# In a practice round: lift off, ride it to the top, and go up with it.
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var player = main.player
	player.global_position = Vector3(0.0, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	await frames(10)
	player.force_possess("rocket_star")
	await frames(20)
	var ground: float = player.global_position.y
	check(player.possessed_type == "rocket_star" and in_round(), "a demon can be a rocket")
	check(player.try_animate() and not player.try_animate(), "E lights it, once")
	var top := ground
	var waited := 0
	while in_round() and waited < 400:
		await physics_frame
		waited += 1
		top = maxf(top, player.global_position.y)
	check(top - ground > 9.0 and top - ground < 24.0, "it shoots straight up (%.1f m)" % (top - ground))
	check(not in_round() and waited > 60 and waited < 300, "...and bursts at the top with the demon in it: the round is over (after %d frames)" % waited)
	await frames(10)
	var cam_y: float = player.pivot.global_position.y
	check(player.linger_left > 1.0 and cam_y - ground > 9.0 and player.spring.spring_length > 7.0,
			"the camera stays up there, pulled back, to watch the burst (%.1f m up, %.1f s left)" % [cam_y - ground, player.linger_left])
	await frames(30)
	check(absf(player.pivot.global_position.y - cam_y) < 0.05, "...and does not move while it does")

	# Again, letting go on the way up: no burst, and the demon lives.
	main.role = "demon"
	main.start_practice()
	await frames(20)
	player = main.player
	player.global_position = Vector3(0.0, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	await frames(10)
	player.force_possess("rocket_big")
	await frames(20)
	check(player.try_animate(), "a second rocket lifts off")
	await frames(45)
	var up_there: float = player.global_position.y
	player.unpossess()
	check(player.possessed_type == "" and up_there > 4.0, "the demon changes back on the way up (%.1f m)" % up_there)
	await frames(200)
	check(in_round() and player.role == "demon", "...and no burst comes: still in the round")
	player.force_possess("rocket_big")
	await frames(10)
	check(player.possessed_type == "rocket_big" and player.try_animate(), "a rocket again, it can be lit again")
	player.unpossess()
	await frames(160)
	check(in_round(), "...and let go of again")

	# The burst itself (what every screen draws when the host says so).
	var before: int = main.fx_parent().get_child_count()
	main.fx("firework", [Vector3(0, 20, 0), "rocket_big"])
	main.fx("firework", [Vector3(0, 20, 0), "not_a_rocket"])
	main.fx("firework", ["junk"])
	await frames(3)
	var bursts: int = get_nodes_in_group("fx_burst").size()
	check(bursts == 1 and main.fx_parent().get_child_count() > before, "a rocket's burst is drawn where the host says; junk draws nothing (%d)" % bursts)
	var seen := bursts
	for _f in 240:
		await physics_frame
		seen = maxi(seen, get_nodes_in_group("fx_burst").size())
	check(seen == 3, "a grand finale breaks three times (%d)" % seen)

	# ---- Creative: switchable props are marked ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	if ed != null:
		var marked := 0
		var unmarked_switchable := 0
		var marked_plain := 0
		for e: Array in ed._palette_buttons:
			var b: Button = e[0]
			var has_mark: bool = ed._switch_mark() in b.text
			if e[3] and has_mark:
				marked += 1
			elif e[3]:
				unmarked_switchable += 1
			elif has_mark:
				marked_plain += 1
		check(marked > 60 and unmarked_switchable == 0 and marked_plain == 0, "in Creative every prop that does something with E is marked, and nothing else is (%d)" % marked)
		var i: int = ed.place("prop", Vector3(30, 0, 30))
		check(i >= 0, "the editor still places props")
	else:
		check(false, "the editor opened for the Creative checks")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
