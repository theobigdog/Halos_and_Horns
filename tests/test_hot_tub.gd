# The hot tub (Dec 25; hot_tub.gd): every look builds; a map keeps its lights, color and jets and drops junk; at any size its box
# is what the size says and nothing is stretched; one walks up its steps and into the water, stands on a seat and in the well, and
# gets out again, as an angel, a demon and a disguise; its water is water_deep.gd's, stirred alike by a real prop and a demon; the
# lights keep the street lamps' hours; the button on it turns it all off and on, on a link of its own or on the tub's; nothing about
# it goes by who is in it; Creative's three rows.
#   godot --headless --fixed-fps 60 -s res://tests/test_hot_tub.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Deep = preload("res://scripts/water_deep.gd")
const Tub = preload("res://scripts/hot_tub.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Lamp = preload("res://scripts/lamp.gd")

var main: Node
var player: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func piece(at: Array, more := {}) -> Dictionary:
	return {"type": "building", "kind": "hot_tub", "pos": at}.merged(more)


func start(pieces: Array, time := "day") -> void:
	main.load_map(MapData.clean({"size": 60, "time": time, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)


func tubs() -> Array:
	return main.world_root.find_children("*", "Node3D", true, false).filter(func(n): return n is Tub.Tub)


func go(dir: Vector2, n: int, more := {}) -> Vector3:
	player.rotation = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	player.test_input = {"dir": dir}.merged(more)
	await frames(n)
	player.test_input = {}
	return player.global_position


func boxes_of(n: Node3D, xf: Transform3D, out: Array) -> void:
	xf = xf * n.transform
	if n is MeshInstance3D and not str(n.name) in ["Steam", "Bubbles"]:
		out.append(xf * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		if c is Node3D:
			boxes_of(c, xf, out)


func _run() -> void:
	await frames(5)
	# ---- the list, the map ----
	var bad := []
	for look in 4:
		var n := HB.make("hot_tub", look)
		var tris := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			tris += mi.mesh.get_faces().size() / 3
		if tris > 40000 or Tub.button(n) == null or n.find_children("*", "GPUParticles3D", true, false).size() + n.find_children("*", "CPUParticles3D", true, false).size() > 0 \
				or n.find_children("*", "Light3D", true, false).any(func(l): return l.shadow_enabled):
			bad.append("%d: %d triangles" % [look, tris])
		n.free()
	check(bad.is_empty() and HB.KINDS.has("hot_tub") and Looks.names("hot_tub").size() == 4 and HB.scalable("hot_tub"), "four looks, each under 40,000 triangles, a button on each, no shadow light %s" % [bad])
	var code := Tub.water_code()
	check([Tub.W_TOP, Tub.W_SUDS, Tub.W_BUMP, Tub.W_LAST].all(func(t: String) -> bool: return code.count(t) == 1), "its water's shader is the deep water's with four things put in, each once")
	var got := []
	for e: Array in [[{}, "- - -"], [{"tub_lights": "off", "tub_color": "pink", "tub_jets": "off"}, "off pink off"], [{"tub_lights": "dusk"}, "dusk - -"], [{"tub_lights": 3, "tub_color": "mud", "tub_jets": "on"}, "- - -"]]:
		var p: Dictionary = MapData.clean({"size": 40, "pieces": [piece([0, 0, 0], e[0])]})["pieces"][0]
		var is_now := "%s %s %s" % [p.get("tub_lights", "-"), p.get("tub_color", "-"), p.get("tub_jets", "-")]
		if is_now != e[1]:
			got.append([e, is_now])
	check(got.is_empty() and not MapData.clean({"size": 40, "pieces": [{"type": "building", "kind": "fountain", "pos": [0, 0, 0], "tub_jets": "off"}]})["pieces"][0].has("tub_jets"), "a map keeps its lights, color and jets, drops junk, and only on a tub %s" % [got])

	# ---- at a size ----
	var one: Node3D = HB.make("hot_tub", 1)
	var unit := HB.size("hot_tub")
	for s: Vector3 in [Vector3(0.2, 0.3, 0.2), Vector3(0.6, 0.7, 0.6), Vector3(2, 1.3, 1.4), Vector3(1, 2.5, 1), Vector3(5, 1, 3), Vector3(10, 10, 10)]:
		one.scale = s
		var boxes := []
		boxes_of(one, Transform3D(), boxes)
		var box: AABB = boxes[0]
		for b: AABB in boxes:
			box = box.merge(b)
		var is_now := Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0)
		if (is_now - unit * s).abs() > Vector3(0.12, 0.12, 0.12) or absf(is_now.x - unit.x * s.x) > 0.12 or absf(is_now.y - unit.y * s.y) > 0.12 or absf(is_now.z - unit.z * s.z) > 0.12:
			bad.append("at %s: %s, not %s" % [s, is_now, unit * s])
		for n: Node3D in one.find_children("*", "MeshInstance3D", true, false) + one.find_children("*", "StaticBody3D", true, false):
			var at := n.transform
			var up := n.get_parent() as Node3D
			while up != null:
				at = up.transform * at
				up = up.get_parent() as Node3D
			if not at.basis.get_scale().is_equal_approx(Vector3.ONE):
				bad.append("at %s: %s is stretched" % [s, n.name])
				break
	one.scale = Vector3.ONE
	check(bad.is_empty() and one.find_child("Fit", true, false) == null and Tub._sized.size() <= Tub.KEPT, "at any size its box is what the size says and nothing in it is stretched %s" % [bad])
	one.free()

	# ---- in and out ----
	await start([piece([0, 0, 0]), piece([12, 0, 0], {"size": [1.8, 1.4, 1.5]}), piece([-12, 0, 0], {"size": [1.0, 0.7, 1.0], "look": 1}), piece([0, 0, -14], {"look": 3, "size": [2, 2.4, 2]})])
	for e: Array in [[0.0, 0.0, Vector3.ONE], [12.0, 0.0, Vector3(1.8, 1.4, 1.5)], [-12.0, 0.0, Vector3(1.0, 0.7, 1.0)], [0.0, -14.0, Vector3(2, 2.4, 2)]]:
		var d := Tub.dims(e[2])
		var mid := Vector3(e[0], 0, float(e[1]) + float(d["z"]))
		var half: Vector2 = d["half"]
		for who: String in ["angel", "demon", "sport_beachball"]:
			player.unpossess()
			player.set_role("angel" if who == "angel" else "demon")
			player.velocity = Vector3.ZERO
			player.global_position = mid + Vector3(0, 0.05, half.y + 1.2 + float(d["tread"]) * int(d["steps"]))
			await frames(5)
			if who == "sport_beachball":
				player.force_possess(who)
				await frames(3)
				player.global_position = mid + Vector3(0, float(d["h"]) + 0.6, 0)
				await frames(90)
			else:
				var pace := 3.0
				var over := false
				for i in 200:
					await go(Vector2(0, -1), 1)
					if player.global_position.z < mid.z + half.y * 0.25:
						over = true
						break
				await frames(60)
				if not over:
					bad.append("%s doesn't get in at %s: %s" % [who, e[2], player.global_position])
			var under := Deep.depth_at(self, player.global_position)
			var inside := absf(player.global_position.x - mid.x) < half.x and absf(player.global_position.z - mid.z) < half.y
			if under < 0.05 or not inside:
				bad.append("%s isn't in the water at %s: %s (%.2f under)" % [who, e[2], player.global_position, under])
			# out over the side, never stuck in it
			var out := false
			for i in 12:
				await go(Vector2(1, 0) if i % 2 == 0 else Vector2(0, 1), 50, {"jump": true})
				if absf(player.global_position.x - mid.x) > half.x + 0.2 or absf(player.global_position.z - mid.z) > half.y + 0.2:
					out = true
					break
			if not out:
				bad.append("%s can't get out at %s: %s" % [who, e[2], player.global_position])
	check(bad.is_empty(), "an angel and a demon walk up the steps and into the water of four sizes, a ball drops in, and all get out %s" % [bad])
	var flat := []
	for t: Node3D in tubs():
		var w: Node3D = t.find_child("Bath", true, false)
		flat.append(w is Deep and w.is_in_group(Deep.WADED))
	check(flat.size() == 4 and flat.all(func(b): return b), "...it is water like any other that is waded in %s" % [flat])

	# ---- who is in it is none of its business ----
	await start([piece([0, 0, 0], {"tub_color": "blue"})])
	var t: Node3D = tubs()[0]
	await frames(20)
	var states := []
	for who: String in ["", "demon", "crate"]:
		player.unpossess()
		player.set_role("demon")
		player.global_position = Vector3(0, 0.8, -0.3) if who != "" else Vector3(9, 0.1, 9)
		if who == "crate":
			player.force_possess("crate")
		await frames(60)
		states.append([t.glow, t.boil, t.light.light_energy, t.light.light_color, t.water.get_shader_parameter("jets"), t.sound.volume_db])
	check(states[0] == states[1] and states[0] == states[2], "lights, jets and sound are the same with nobody in it, a demon, or a crate that is one %s" % [states])
	player.unpossess()
	player.global_position = Vector3(9, 0.1, 9)

	# ---- the hours ----
	var seen := {}
	for time in ["day", "dusk", "night"]:
		await start([piece([-6, 0, 0]), piece([0, 0, 0], {"tub_lights": "dusk"}), piece([6, 0, 0], {"tub_lights": "off", "tub_jets": "off"})], time)
		await frames(130)
		var all := tubs()
		all.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
		seen[time] = all.map(func(n): return [n.light.visible, n.foam.visible])
	check(seen["day"] == [[true, true], [false, true], [false, false]] and seen["night"] == [[true, true], [true, true], [false, false]] and seen["dusk"] == seen["night"], "on, dusk to dawn, and off: as the street lamps have it %s" % [seen])
	check(Tub.Tub.color_now("red", 5.0) == Tub.COLORS["red"] and Tub.Tub.color_now("", 100.0) == Tub.Tub.color_now("", 100.0 + Tub.EACH * Tub.ROUND.size()) and Tub.Tub.color_now("", 0.0) != Tub.Tub.color_now("", Tub.EACH), "one color stays; changing ones go round by the clock")

	# ---- its button ----
	await start([piece([0, 0, 0], {"tub_lights": "dusk"}), piece([8, 0, 0], {"power": 2}), {"type": "building", "kind": "power_plate_modern", "pos": [8, 0, 8], "power": 2}, piece([-8, 0, 0], {"tub_lights": "off", "tub_jets": "off"})])
	var by := func(x: float) -> Node3D: return tubs().filter(func(n): return absf(n.global_position.x - x) < 1.0)[0]
	var trig := PowerLinks.all_triggers()
	check(trig.size() == 4, "three buttons and a plate, all of them triggers (%d)" % trig.size())
	var a: Node3D = by.call(0.0)
	var b: Node3D = by.call(8.0)
	var c: Node3D = by.call(-8.0)
	var steps := []
	for n in 3:
		steps.append([a.wants(), b.wants(), c.wants()])
		PowerLinks.host_fire(Tub.button(a))
		PowerLinks.host_fire(Tub.button(b))
		PowerLinks.host_fire(Tub.button(c))
		await frames(30)
	check(steps[0] == [[false, true], [true, true], [false, false]] and steps[1] == [[false, false], [false, false], [true, true]] and steps[2] == steps[0], "a press turns what runs off, or all of it on, each tub on its own, and the next takes it back %s" % [steps])
	var was: Array = b.wants()
	PowerLinks.host_fire(trig.filter(func(n): return n != Tub.button(a) and n != Tub.button(b) and n != Tub.button(c))[0])
	await frames(30)
	check(b.wants() != was, "...and a plate on the tub's link does the same")
	player.set_role("demon")
	player.unpossess()
	player.global_position = Tub.button(a).global_position + Vector3(0, -0.6, 0.7)
	player.global_position.y = 0.05
	player.rotation = Vector3.ZERO
	player.pivot.rotation = Vector3.ZERO
	await frames(10)
	check(PowerLinks.pick(player) == Tub.button(a) and PowerLinks.reach_ok(Tub.button(a), player.global_position), "...one in front of the panel has the button in reach")

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	var i: int = ed.place("building:hot_tub", Vector3(6, 0, 6))
	ed.select(i)
	await frames(2)
	var rows: bool = ["tub_lights", "tub_color", "tub_jets"].all(func(k): return ed._rows[k].visible)
	ed._tub_picks["tub_lights"][0].item_selected.emit(2)
	ed._tub_picks["tub_color"][0].item_selected.emit(3)
	ed._tub_picks["tub_jets"][0].item_selected.emit(1)
	await frames(3)
	var p: Dictionary = ed.piece(i)
	var shown: Node3D = ed.nodes[i] if ed.nodes[i] is Tub.Tub else ed.nodes[i].find_children("*", "Node3D", true, false).filter(func(n): return n is Tub.Tub)[0]
	check(rows and p.get("tub_lights") == "dusk" and p.get("tub_color") == Tub.COLOR_KEYS[3] and p.get("tub_jets") == "off" and shown.lights == "dusk" and shown.jets == "off", "Creative's three rows set lights, color and jets, and show it at once %s" % [p])
	for k in ["tub_lights", "tub_color", "tub_jets"]:
		ed._tub_picks[k][0].item_selected.emit(0)
	await frames(3)
	p = ed.piece(i)
	check(not p.has("tub_lights") and not p.has("tub_color") and not p.has("tub_jets"), "...and back, which a map doesn't store")
	ed.select(ed.place("building:fountain", Vector3(-6, 0, 6)))
	await frames(2)
	check(not ed._rows["tub_lights"].visible, "a fountain has none of them")
	print("FAILURES: %d" % failures if failures else "ALL PASS")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
