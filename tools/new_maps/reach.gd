# Feels out where players can stand and walk on a map (headless, about 20 s), for reach.py, which says what is wrong with it: closed
# pockets, places with one way in, spots a demon gets to and an angel can't come near. Hedges count as solid, doors as open.
#   godot --headless --path . -s res://tools/new_maps/reach.gd -- --map=res://tools/previews/undercroft.json
# then: python tools/new_maps/reach.py tools/previews/undercroft
# Writes <map>.reach: five floats for each spot of floor: x, z, y, free height above it, who fits (1 angel, 2 demon, 4 demon crouched,
# 8 angel crouched). A spot is any floor in a 0.3 m grid, on every storey.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Bodies = preload("res://scripts/bodies.gd")
const CELL := 0.3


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
	for p: Dictionary in m["pieces"]:
		var kind := ""
		if p["type"] == "ground":
			kind = load("res://scripts/ground_block.gd").KINDS.keys()[int(p["look"])]
		if "hedge" in kind:
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = MapData.vec(p["size"])
			shape.shape = box
			body.add_child(shape)
			main.world_root.add_child(body)
			body.position = MapData.vec(p["pos"]) + Vector3(0, box.size.y * 0.5, 0)
			body.rotation_degrees = MapData.vec(p.get("rot", [0, 0, 0]))
	for leaf: Node in main.world_root.find_children("Leaf*", "StaticBody3D", true, false):   # (doors open: E)
		leaf.collision_layer = 0
	for i in 4:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = main.world_root.get_world_3d().direct_space_state
	var shapes := []
	for e: Array in [["angel", 1.0], ["demon", 1.0], ["demon", 0.62], ["angel", 0.62]]:
		var c: CapsuleShape3D = Bodies.make_shape(e[0])
		c.height = maxf(c.height * e[1], c.radius * 2.0 + 0.05)
		c.radius *= 0.94
		shapes.append(c)
	var half: float = m["size"]
	var top: float = float(m["ceiling"]) - 0.2
	var out := PackedFloat32Array()
	var n := int(half * 2.0 / CELL)
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.collision_mask = 1
	for i in n:
		for j in n:
			var x := -half + (i + 0.5) * CELL
			var z := -half + (j + 0.5) * CELL
			if not main.EDGE.within(x, z, 0.1):
				continue
			var y := top
			for storey in 12:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y, z), Vector3(x, -3.0, z), 1))
				if hit.is_empty():
					break
				var at: float = hit["position"].y
				y = at - 0.06
				if hit["normal"].y < 0.6 or not hit["collider"] is StaticBody3D:
					continue
				var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, at + 0.05, z), Vector3(x, at + 12.0, z), 1))
				var free: float = 12.0 if up.is_empty() else float(up["position"].y) - at
				var who := 0
				for k in 4:
					var c: CapsuleShape3D = shapes[k]
					if free < c.height:
						continue
					ask.shape = c
					# (on a slope a round foot stands higher over the point right under it)
					ask.transform = Transform3D(Basis.IDENTITY, Vector3(x, at + 0.09 + c.radius * (1.0 / hit["normal"].y - 1.0) + c.height * 0.5, z))
					if space.intersect_shape(ask, 1).is_empty():
						who |= 1 << k
				if who > 0:
					out.append_array([x, z, at, free, float(who)])
	var f := FileAccess.open(path.get_basename() + ".reach", FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	print("%d spots of floor" % (out.size() / 5))
	OS.kill(OS.get_process_id())
