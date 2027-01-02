# Which loose props stand in a wall as a round deals them? (tests/test_shove_walls.gd measures; this only looks at the start of rounds.)
#   godot --headless --fixed-fps 60 -s res://tools/deal_walls.gd -- --maps=cloud_nine --rounds=12
extends "res://tests/test_shove_walls.gd"


func _run() -> void:
	while main.graphics == null or main.world_root == null:
		await process_frame
	for m: String in str(args.get("maps", "cloud_nine")).split(","):
		var map: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/%s.json" % m)))
		await main.load_map(map)
		var found := {}
		for s in int(args.get("rounds", "12")):
			main._reset_round_props(s + 1)
			for i in 3:
				await physics_frame
			for i in main.props.size():
				var p: Node3D = main.props[i]
				if not is_instance_valid(p):
					continue
				var type := str(p.get_meta("prop_type", ""))
				if PropLib.is_fixed(type) or not PropLib.TYPES.has(type) or PropLib.hangs(type):
					continue
				var skip: Array[RID] = [p.get_rid()]
				var at := Transform3D(p.global_basis.orthonormalized(), p.global_transform * Vector3(0, PropLib.height(type) * 0.5, 0))
				var w := _walls(type, at, skip)
				if not w.is_empty():
					var key := "%s at %.1v" % [type, at.origin]
					found[key] = [int(found.get(key, [0])[0]) + 1, str(main.get_path_to(w[0])).right(50), at.basis.y]
		print("DEAL  %s: %d" % [m, found.size()])
		for k: String in found:
			print("   ", k, "  rounds ", found[k])
	print("DONE")
	quit()
