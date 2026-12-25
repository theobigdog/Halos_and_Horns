# Is an indoor map shut? A ball as thick as a crouched demon (they fly, too) floats from the demons' start to wherever it fits (headless, about
# a minute), and this prints how high it came over each part of the map, and where it got past the edge or up to the map's invisible lid.
#   godot --headless --path . -s res://tools/new_maps/leaks.gd -- --map=res://tools/previews/undercroft.json
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const CELL := 0.25
const BALL := 0.2


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			path = a.trim_prefix("--map=")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var m: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
	await main.load_map(m)
	for leaf: Node in main.world_root.find_children("Leaf*", "StaticBody3D", true, false):   # (doors open: E)
		leaf.collision_layer = 0
	for i in 4:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = main.world_root.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = BALL
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 1
	var half: float = m["size"]
	var n := int(half * 2.0 / CELL)
	var up := int(float(m["ceiling"]) / CELL)
	var seen := PackedByteArray()
	seen.resize(n * n * up)
	var start := Vector3.ZERO
	for p: Dictionary in m["pieces"]:
		if p["type"] == "demon_spawn":
			start = MapData.vec(p["pos"]) + Vector3(0, 0.6, 0)
	var todo := PackedInt32Array([int((start.x + half) / CELL) + n * (int((start.z + half) / CELL) + n * int(start.y / CELL))])
	seen[todo[0]] = 1
	var steps := [1, -1, n, -n, n * n, -n * n]
	var tops := {}
	var count := 0
	var worst := 0.0
	var at := Vector3.ZERO
	var out := 0
	while not todo.is_empty():
		var c := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		var x := c % n
		var z := (c / n) % n
		var y := c / (n * n)
		var p := Vector3(-half + (x + 0.5) * CELL, (y + 0.5) * CELL, -half + (z + 0.5) * CELL)
		ask.transform.origin = p
		if not space.intersect_shape(ask, 1).is_empty():
			continue
		count += 1
		if p.y > worst:
			worst = p.y
			at = p
		var part := Vector2i(floori((p.x + 28.5) / 3.0), floori((p.z + 28.5) / 3.0))
		tops[part] = maxf(tops.get(part, 0.0), p.y)
		if x == 0 or z == 0 or x == n - 1 or z == n - 1 or y == up - 1:
			out += 1
			if out < 6:
				print("  ! out at %.1v" % p)
			continue
		if y == 0:
			continue
		for s: int in steps:
			if seen[c + s] == 0:
				seen[c + s] = 1
				todo.append(c + s)
	print("%d m3 of air, highest %.1f at %.1v, %d ways out" % [count * CELL * CELL * CELL, worst, at, out])
	for z in 19:
		var row := ""
		for x in 19:
			row += "%5.1f" % tops[Vector2i(x, z)] if tops.has(Vector2i(x, z)) else "    ."
		print(row)
	OS.kill(OS.get_process_id())
