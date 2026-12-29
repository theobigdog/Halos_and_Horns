# The little rowing boats one can become (boat_props.gd, Dec 28): how big and how finely made they are, where Creative has them, and that a
# demon who takes one over, copies one or is caught as one stands where the real one stood, on land, on a thin sheet of water and in deep
# water. How they go when they are shoved: tests/test_shoves.gd and test_water.gd have one among their things.
#   godot --headless --fixed-fps 60 -s res://tests/test_boat.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Boats = preload("res://scripts/boat_props.gd")
const Cats = preload("res://scripts/palette_cats.gd")

var main: Node
var player: Node
var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(3)
	_as_built()
	var pieces := [{"type": "demon_spawn", "pos": [0, 0.1, 16]}, {"type": "angel_spawn", "pos": [0, 0.1, -16]},
		{"type": "water", "size": [8, 0.06, 8], "pos": [-10, 0.03, 0]}, {"type": "water", "size": [8, 0.06, 8], "pos": [10, 0.03, 0], "depth": 0.9, "wade": true}]
	for x: float in [-10.0, 0.0, 10.0]:
		pieces.append({"type": "prop", "prop": "rowboat_red", "pos": [x, 0.0, 0]})
	main.load_map(MapData.clean({"name": "Boats", "size": 40, "ceiling": 20, "random_props": 0, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(60)
	var real: Array = main.props.filter(func(p: Node) -> bool: return is_instance_valid(p) and str(p.get_meta("prop_type", "")) == "rowboat_red")
	check(real.size() == 3, "three of them on a map (%d)" % real.size())
	for p: Node3D in real:
		await _taken_over(p)
	print("%s: %d ok, %d failed" % ["ALL PASSED" if failures == 0 else "FAILED", passes, failures])
	quit(1 if failures else 0)


func _as_built() -> void:
	for id: String in Boats.SPECS:
		var v: Node3D = PropLib.make_visual(id)
		root.add_child(v)
		var tris := 0
		var box := AABB()
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				tris += mi.mesh.surface_get_array_index_len(s) / 3
			var b := mi.global_transform * mi.mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var t: Dictionary = PropLib.TYPES[id]
		check(tris > 1000 and tris < 14000, "%s: %d triangles" % [id, tris])
		check((box.size - t["size"]).abs().length() < 0.01 and absf(box.position.y) < 0.004 and Vector2(box.get_center().x, box.get_center().z).length() < 0.01, "...as big as its box, on the ground, in the middle (%s)" % box)
		check(PropLib.in_palette(id) and Cats.cats(id) == Boats.cats(id) and Cats.cats(id).all(func(c: String) -> bool: return Cats.ORDER.has(c)), "...in the palette: %s" % ", ".join(Cats.cats(id)))
		check(not PropLib.is_small(id) and ResourceLoader.exists("res://assets/thumbs/prop_%s.png" % id), "...big enough to hide as, with a picture")
		v.free()


# Where its keel is: a real one's and a disguise's.
func keel(n: Node3D) -> float:
	if n == player:
		return n.global_position.y
	return n.global_position.y - PropLib.origin_height("rowboat_red", n.global_basis.orthonormalized())


func _taken_over(p: Node3D) -> void:
	var at := p.global_position
	var where: String = "on a thin sheet" if at.x < -5.0 else ("in deep water" if at.x > 5.0 else "on land")
	var low := keel(p)
	check(p.global_basis.y.normalized().dot(Vector3.UP) > 0.999, "%s it lies level, its keel at %.2f" % [where, low])
	player.unpossess()
	player.global_position = Vector3(at.x, 0.05, 3.0 if absf(at.x) < 5.0 else 5.0)
	player.velocity = Vector3.ZERO
	await frames(5)
	main._authority_possess(player, 0, p.get_meta("prop_index"))
	await frames(60)
	check(player.possessed_type == "rowboat_red" and player.possessed_index == int(p.get_meta("prop_index")), "...a demon becomes it")
	check(absf(keel(player) - low) < 0.02 and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.02, "...and stands where it stood (%.3f m higher)" % (keel(player) - low))
	player.test_input = {"dir": Vector2(0, -1)}
	var was: Vector3 = player.global_position
	await frames(40)
	player.test_input = {}
	check(player.global_position.distance_to(was) > 0.8, "...and goes (%.1f m in two thirds of a second)" % player.global_position.distance_to(was))
	await frames(40)
	main.authority_release(0, player.global_position, player.rotation.y)
	player.unpossess()
	await frames(10)
