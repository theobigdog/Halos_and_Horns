# The tent (Dec 23, finish_tent.gd): every color in every condition, one size and one solid shape for all of them (what you
# stand on, what stops you and what a bolt hits can't depend on how worn it looks), and it stands open on all four sides.
#   godot --headless --fixed-fps 60 -s res://tests/test_tent.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Models = preload("res://scripts/models.gd")
const Tent = preload("res://scripts/finish_tent.gd")

var main: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261223)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# What is drawn, and what is solid: [triangles, their box] each.
func looked(id: String, style: int) -> Array:
	Models.set_style({"style": style})
	var n: Node3D = Models.make_structure(id)
	Models.set_style({})
	root.add_child(n)
	var out := []
	for solid: bool in [false, true]:
		var tris := 0
		var box := AABB()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if (mi.name == "Solid") != solid:
				continue
			var b: AABB = n.global_transform.affine_inverse() * mi.global_transform * (mi as MeshInstance3D).mesh.get_aabb()
			box = b if tris == 0 else box.merge(b)
			tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
		out.append([tris, box])
	n.free()
	return out


func _run() -> void:
	await frames(3)
	var names: Array = Models.styles(Tent.ID)
	check(names.size() == Tent.COLORS.size() * Tent.CONDITIONS.size() and names.size() == 36, "twelve colors in three conditions (%d)" % names.size())
	var once := {}
	for n in names:
		once[n] = true
	check(once.size() == names.size(), "...each with a name of its own")
	var parts: Array = Tent.parts_of()
	check(parts.size() == 2 and parts[0][1].size() * parts[1][1].size() == names.size(), "...chosen in two rows in Creative")
	var kept := MapData.clean({"pieces": [{"type": "model", "model": Tent.ID, "pos": [0, 0, 0], "style": 35},
			{"type": "model", "model": Tent.ID, "pos": [9, 0, 0]}, {"type": "model", "model": Tent.ID, "pos": [18, 0, 0], "style": 99}]})
	var got: Array = (kept["pieces"] as Array).filter(func(p): return p["type"] == "model").map(func(p): return int(p.get("style", 0)))
	check(got == [35, 0, 35], "a map keeps which it is, and an old map's is the blue and cream one, new %s" % [got])
	var first := []
	for cond in Tent.CONDITIONS.size():
		var l := looked(Tent.ID, cond)
		check(l[0][0] < 40000, "%s: %d triangles" % [Tent.CONDITIONS[cond], l[0][0]])
		var b: AABB = l[0][1]
		check(b.position.y > -0.001 and b.position.distance_to(Vector3(-1.548, 0, -1.548)) < 0.03 and b.size.distance_to(Tent.SIZE) < 0.05, "...the size it always was (%s)" % b.size)
		if first.is_empty():
			first = l
		check(l[1][0] == first[1][0] and (l[1][1] as AABB).is_equal_approx(first[1][1]) and l[1][0] > 0, "...and as solid as the new one (%d triangles)" % l[1][0])

	# ---- in a round: in on one side and out on the other, both ways, new and tattered
	main.load_map(MapData.clean({"name": "Tents", "size": 30, "ceiling": 30, "random_props": 0, "pieces": [
		{"type": "demon_spawn", "pos": [0, 0.1, 12]}, {"type": "angel_spawn", "pos": [0, 0.1, -12]},
		{"type": "model", "model": Tent.ID, "pos": [-6, 0, 0], "style": 0}, {"type": "model", "model": Tent.ID, "pos": [6, 0, 0], "style": 2}]}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	var p: Node = main.player
	for x: float in [-6.0, 6.0]:
		for turn: float in [0.0, PI * 0.5]:
			var from := Vector3(x, 0.02, 0) + Vector3(0, 0, 3).rotated(Vector3.UP, turn)
			p.velocity = Vector3.ZERO
			p.global_position = from
			p.rotation.y = turn
			p.test_input = {"dir": Vector2(0, -1)}
			var up := 0.0
			for i in 75:
				await physics_frame
				up = maxf(up, p.global_position.y)
			var gone: Vector3 = p.global_position - from
			check(gone.length() > 5.0 and up < 0.1, "you walk straight through the %s one, from %s (%.1f m)" % ["new" if x < 0.0 else "tattered", "the front" if turn == 0.0 else "the side", gone.length()])
			p.test_input = {}
		# (and on top: the same height on both)
	var tops := []
	for x: float in [-6.0, 6.0]:
		for off: Vector2 in [Vector2(0.9, 0.3), Vector2(-0.4, 1.2)]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x + off.x, 6, off.y), Vector3(x + off.x, 0.5, off.y), 1)
			var hit: Dictionary = main.get_viewport().find_world_3d().direct_space_state.intersect_ray(q)
			tops.append(snappedf(hit["position"].y, 0.001) if not hit.is_empty() else -1.0)
	check(tops[0] > 2.2 and tops[0] == tops[2] and tops[1] == tops[3], "...and the roof holds you at the same height on both, rips or no %s" % [tops])
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
