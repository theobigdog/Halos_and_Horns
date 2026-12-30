# A medieval street's signs and wagons (village_street.gd) and the everyday ceiling lamps (ceiling_lamps.gd): that each is listed, as big
# as the catalog says, within its budget in every look, solid where one can stand and open where one can hide, and that the lamps light,
# dim and switch like the other lamps of their family. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_village_street.gd
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const MapData = preload("res://scripts/map_data.gd")
const Street = preload("res://scripts/village_street.gd")
const Ceiling = preload("res://scripts/ceiling_lamps.gd")
const LightDim = preload("res://scripts/light_dim.gd")
const Power = preload("res://scripts/power_links.gd")
const Fronts = preload("res://scripts/piece_fronts.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Lamp = preload("res://scripts/lamp.gd")

const LAMPS := ["chandelier_wheel", "ceiling_enamel", "ceiling_globes"]
const MOST := 40000        # (a structure: tests/test_models.gd)
const STEP := Vector3(0, 0.02, 0)

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


func _run() -> void:
	_listed()
	_sizes()
	for id: String in ["village/wagon_covered", "village/wagon_hay", "village/wagon_coach", "village/wagon_broken"]:
		await _wagon(id)
	for id: String in Street.TRADES + ["village/sign_crossroads", "village/sign_notice", "village/sign_stake"]:
		await _sign(id)
	for kind: String in LAMPS:
		await _lamp(kind)
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _listed() -> void:
	var lost := []
	for id: String in Street.BUILDERS:
		var kind := "model:" + id
		if not Models.has(id) or Models.is_building_block(id) or str(Menus.family(kind)) == "" and id in Street.TRADES or not Fronts.has(kind):
			lost.append(id)
		var kept: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": id, "pos": [1, 0, 2], "look": 3}]})
		if str(kept["pieces"][0].get("model", "")) != id or int(kept["pieces"][0].get("look", 0)) != 3:
			lost.append(id + " on a map")
	check(Street.BUILDERS.size() == 13 and lost.is_empty(), "thirteen signs and wagons: in the catalog, with a front, and a map keeps them %s" % [lost])
	check(Street.TRADES.all(func(id: String) -> bool: return Menus.family("model:" + id) == "Trade sign" and Fronts.hangs("model:" + id)), "the six trade signs share a fly-out and hang on walls")
	check(LAMPS.all(func(k: String) -> bool: return HB.KINDS.has(k) and k in HB.HOLY_LIGHTS and HB.KINDS[k] == HB.HolyLights.KINDS[k] and HB.scalable(k)), "the ceiling lamps are lights like the sconces and chandeliers")
	var at := HB.HOLY_LIGHTS.find("chandelier_wheel")
	check(at > HB.HOLY_LIGHTS.find("lamp_post_5") and HB.KINDS.keys().find("chandelier_wheel") > HB.KINDS.keys().find("sticker"), "...listed after every older kind (maps store the place)")
	var bare := []
	for m: Material in Street.materials() + Ceiling.BUCKETS.map(func(b: String) -> Material: return Ceiling.material(b)):
		if m == null:
			bare.append(m)
	check(bare.is_empty(), "every material of their own is there to be warmed up (fx_warmup.gd)")


# The catalog's size is what stands there, the origin the middle of its foot; every look keeps the budget.
func _sizes() -> void:
	for id: String in Street.BUILDERS:
		var s := Street.built_size(id)
		check((s - Models.size(id)).abs()[(s - Models.size(id)).abs().max_axis_index()] < 0.006, "%s stands as big as the catalog says (%s, there %s)" % [id, s.snappedf(0.001), Models.size(id)])
		var most := 0
		var foot := 1.0
		for look in 8:
			var n: Node3D = Models.instance(id, Vector3.ONE, look)
			most = maxi(most, triangles(n))
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				foot = minf(foot, mi.get_aabb().position.y)
			n.free()
		check(most > 400 and most < MOST and absf(foot) < 0.002, "%s: %d triangles in its fullest look, its foot on the ground" % [id, most])


func _put(id: String) -> Node3D:
	var n: Node3D = Models.make_structure(id)
	root.add_child(n)
	await physics_frame
	await physics_frame
	return n


# Is there room for somebody `high` tall and as wide as a player at `at` (their feet)?
func _free(at: Vector3, high := 1.75, r := 0.3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(high, r * 2.0)
	q.shape = c
	q.transform = Transform3D(Basis(), at + Vector3(0, c.height * 0.5, 0) + STEP)
	return root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# How high one lands at (x, z), looking straight down (-1: nothing there).
func _top(x: float, z: float, from := 6.0) -> float:
	var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, -1.0, z)))
	return -1.0 if hit.is_empty() else (hit["position"] as Vector3).y


func _wagon(id: String) -> void:
	var n := await _put(id)
	var s := Models.size(id)
	check(not Models.faces(id).is_empty() and Models.faces(id).size() / 3 < 1200, "%s: what one bumps into is a plain shape of its own (%d triangles)" % [id, Models.faces(id).size() / 3])
	check(not _free(Vector3(0, 0, 0)) and _free(Vector3(s.x * 0.5 + 0.4, 0, 0)) and _free(Vector3(0, 0, s.z * 0.5 + 0.4)), "%s: solid, and nothing unseen stands round it" % id)
	var top := _top(0.0, 0.0)
	check(top > 0.4 and top < s.y + 0.02, "%s: one lands on it, %.2f m up" % [id, top])
	if id == "village/wagon_covered":
		var floor_y := _top(0.0, 0.0, 1.7)
		check(floor_y > 0.6 and floor_y < 1.1, "...under its canvas there is a floor, %.2f m up" % floor_y)
		var through := true
		for i in 13:
			through = through and _free(Vector3(0, floor_y, -1.2 + 0.2 * i), 1.1)
		check(through, "...and room to crouch from end to end")
		check(top > floor_y + 1.1, "...and the canvas carries whoever jumps on it (%.2f m)" % top)
	n.free()
	await physics_frame


func _sign(id: String) -> void:
	var n := await _put(id)
	var s := Models.size(id)
	var hung := id in Street.TRADES
	check(Models.faces(id).size() / 3 > 11 and Models.faces(id).size() / 3 < 1200, "%s: solid, a plain shape (%d triangles)" % [id, Models.faces(id).size() / 3])
	check(_free(Vector3(0, 0, s.z * 0.5 + 0.35)), "%s: nothing unseen before it" % id)
	if hung:
		check(s.z > 0.75 and s.z < 1.3 and s.y > 0.8 and s.y < 1.4 and s.x < 0.3, "%s: stands out from its wall, side on to the street (%s)" % [id, s.snappedf(0.01)])
	else:
		check(not _free(Vector3(0, 0, 0)), "%s: one runs into its post" % id)
	n.free()
	await physics_frame


func _lamp(kind: String) -> void:
	var n: Node3D = HB.make(kind, 0)
	root.add_child(n)
	await process_frame
	var light: OmniLight3D = n.find_child("Light", true, false)
	var lamp: Node = n.find_child("Lamp", true, false)
	var s := HB.size(kind)
	check(light != null and light.light_energy > 0.4 and light.omni_range >= 5.0 and not light.shadow_enabled and light.light_specular == 0.0, "%s gives light (%.2f, %.1f m)" % [kind, light.light_energy, light.omni_range])
	check(triangles(n) < 14500 and s.y > 0.8 and s.y < 2.2 and s.x < 1.8, "%s: %d triangles, %s" % [kind, triangles(n), s.snappedf(0.01)])
	var low := 9.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).begins_with("Flame"):
			low = minf(low, mi.get_aabb().position.y)
	check(absf(low) < 0.03, "%s: its lowest point is where it is placed (%.3f)" % [kind, low])
	var piece := {"type": "building", "kind": kind, "pos": [0, 0, 0]}
	check(LightDim.takes(piece) and Power.what_switches(piece) == "on / off", "%s has a Brightness and can be switched" % kind)
	Power._lamp(lamp, true)
	var off := not light.visible
	Power._lamp(lamp, false)
	for i in 40:
		await process_frame
	check(off and light.visible, "%s: switched off it is dark, switched back it burns" % kind)
	n.free()
	for step: int in [0, 5, 20]:
		var made := {}
		for bright: int in [LightDim.USUAL, step]:
			var d: Node3D = HB.make(kind, 0)
			LightDim.apply_piece(d, piece.merged({"bright": bright}))
			var shown := 0
			for mi: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
				shown += 1 if mi.material_override != null and mi.material_override in _own(kind) else 0
			made[bright] = [(d.find_child("Lamp", true, false) as Node).base, shown]
			d.free()
		check(is_equal_approx(made[step][0], made[LightDim.USUAL][0] * step / 10.0) and made[step][1] < made[LightDim.USUAL][1], "%s at Brightness %d: its light and its glowing parts both follow" % [kind, step])


# The materials as made (a dimmed part wears a copy).
func _own(kind: String) -> Array:
	var out := []
	var n: Node3D = HB.make(kind, 0)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.material_override)
	n.free()
	return out
