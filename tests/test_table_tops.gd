# What lies on a table lies on what you see, and a demon who becomes it can change back there (Dec 29). A prop is one plain box in play
# (PropLib.make_shape): the joiner's workbench's went up to the peg and the shavings on it, 6 cm over its top, and the dungeon shelves' to
# where nothing is at all. The game put whoever was a tankard on one down half a meter beside it, or, with no room there either, said "No
# room to change here!".
#   godot --headless --fixed-fps 60 -s res://tests/test_table_tops.gd
extends SceneTree

const InItsPlace = preload("res://tests/in_its_place.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Faces = preload("res://tools/make_roof_solids.gd")

# what things are put on, all of them flat on top  (not: the sinks with their tap, the laundry table with the washing on it, the ironing
# board and its iron, the washing machine's panel. Something real stands on those, and their box goes round it)
const TOPS := ["med_workbench", "dungeon/shelves", "dungeon/table_small", "dungeon/table_medium", "restaurant/table_round_A", "bench", "crate"]
const LEAST := 0.045   # m: player.gd's FIT_LIFT is 0.05, and it must be over the box by then

var main: Node
var failures := 0


func _initialize() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# How high the level top is that most of it is, seen from above.
static func top_of(t: String) -> float:
	var raw := PackedVector3Array()
	var v := PropLib.make_visual(t)
	Faces.faces(v, Transform3D(), raw)
	v.free()
	var tm := TriangleMesh.new()
	tm.create_from_faces(raw)
	var d := PropLib.dims(t)
	var hs := []
	for i in 30:
		for j in 30:
			var hit := tm.intersect_ray(Vector3(d.x * ((i + 0.5) / 30.0 - 0.5), d.y + 1.0, d.z * ((j + 0.5) / 30.0 - 0.5)), Vector3.DOWN)
			if not hit.is_empty():
				hs.append((hit["position"] as Vector3).y)
	hs.sort()
	return hs[hs.size() / 2]


func _run() -> void:
	for i in 5:
		await physics_frame
	for t: String in TOPS:
		var over := PropLib.height(t) - top_of(t)
		check(over < LEAST and over > -0.012, "%s: its box ends where its top is (%.3f over it)" % [t, over])
	var small := PropLib.scaled("med_tankard", 0.65)
	for t: String in ["med_workbench", "dungeon/shelves", "dungeon/table_small"]:
		await _on(t, small)
	print("ALL PASSED" if failures == 0 else "FAILED: %d failure(s)" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# A round, one of these with a wall behind it, a small tankard on it: it stays on it, a demon becomes it, lies where it lay, and changes back.
func _on(t: String, thing: String) -> void:
	var top := top_of(t)
	main.load_map(MapData.clean({"size": 40, "ceiling": 20, "random_props": 0, "pieces": [{"type": "prop", "prop": t, "pos": [0, 0, 0]},
			{"type": "prop", "prop": "med_tankard", "scale": 0.65, "pos": [0.1, top, -0.05]}]}))
	main.role = "demon"
	main.start_practice()
	for i in 5:
		await physics_frame
	main.role = "demon"
	main.start_round()
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(6, 4, 0.4)
	wall.add_child(cs)
	wall.position = Vector3(0, 2, -PropLib.dims(t).z * 0.5 - 0.21)
	main.round_root.add_child(wall)
	await physics_frame
	main.time_left = 100000.0
	for i in 90:   # (the props settle a quarter of a second in)
		await physics_frame
	var player: Node = main.player
	player.frozen = false
	var who: int = -1
	for i in main.props.size():
		if is_instance_valid(main.props[i]) and main.props[i].get_meta("prop_type", "") == thing:
			who = i
	var lay: Vector3 = main.props[who].global_position
	check(absf(lay.y - top) < 0.01, "%s: a small tankard put on it is on it once the round has begun (%.3f over its top)" % [t, lay.y - top])
	player.teleport_to(Vector3(0, 0, 3))
	InItsPlace.put(main, who)
	for i in 60:
		await physics_frame
	check(player.possessed_type == thing and player.global_position.distance_to(lay) < 0.012, "...a demon who becomes it lies where it lay (%s, %.3f m off)" % [player.possessed_type, player.global_position.distance_to(lay)])
	var said := [false]
	var no := func() -> void: said[0] = true
	player.no_room.connect(no)
	player.unpossess()
	player.no_room.disconnect(no)
	var aside := Vector2(player.global_position.x - lay.x, player.global_position.z - lay.z).length()
	var need := maxf(Bodies.make_shape("demon").radius - (lay.z + PropLib.dims(t).z * 0.5 + 0.01), 0.0)   # (off the wall behind, as wide as a demon is)
	check(player.possessed_type == "" and not said[0] and aside < need + 0.16, "...and changes back right there, not beside it (%s, %.2f m aside)" % ["no room" if said[0] else "room", aside])
	for i in 20:
		await physics_frame
	check(player.global_position.y > top - 0.03, "...on top of it (%.3f)" % player.global_position.y)
