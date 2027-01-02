# Can anybody stand in mid-air at a column? Drops bodies of both sides, standing and crouched, all round the top of every column of the maps we ship, and
# looks where they come to rest. A round-footed body hangs a little over any edge; where a vault or a beam keeps it from standing on the stone itself, all
# that is left is the hanging. (Jan 1 2027: a demon stood beside a capital of The Undercroft's hall.)
#   godot --headless --fixed-fps 60 -s res://tests/test_perches.gd -- [--maps=undercroft,choir_practice] [--of=column] [--every=1] [--each=1] (which columns of a sort: every 1st, 2nd..., how many)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Buildings = preload("res://scripts/hollow_buildings.gd")
const Player = preload("res://scripts/player.gd")
const OVER := 0.1       # m its middle may be past the last stone under it
var main: Node
var args := {}
var failures := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# How far its middle is from the nearest stone under its feet.
func _past(at: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for ring in range(0, 9):
		for i in (1 if ring == 0 else 16):
			var from := at + Vector3(0, 0.12, 0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * ring * 0.04
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.3, 1)).is_empty():
				return ring * 0.04
	return 0.36


func _run() -> void:
	while main.graphics == null or main.world_root == null:
		await process_frame
	var of := str(args.get("of", "column"))
	for m: String in str(args.get("maps", "undercroft,choir_practice")).split(","):
		var map: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/%s.json" % m)))
		await main.load_map(map)
		for i in 3:
			await physics_frame
		var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
		var all := []
		var seen := {}
		for p: Dictionary in map["pieces"]:
			var kind := str(p.get("kind", ""))
			if not of in kind:
				continue
			var tall := Buildings.size(kind).y * float((p.get("size", [1, 1, 1]) as Array)[1])
			var sort := "%s %s" % [kind, p.get("size", "")]
			seen[sort] = int(seen.get(sort, 0)) + 1
			if int(seen[sort]) % int(args.get("every", "1")) != 0 or int(seen[sort]) > int(args.get("each", "1")) * int(args.get("every", "1")):
				continue   # (one of a sort tells)
			var at := Vector3(p["pos"][0], p["pos"][1], p["pos"][2])
			for role: String in ["demon", "angel"]:
				for low: bool in [false, true]:
					var s: Array = Bodies.solid(role, low)
					for ring in 14:
						for i in 24:
							var x := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5) / 24.0) * (0.3 + ring * 0.07)
							for y: float in [tall + 0.03, tall + 0.15, tall + 0.35]:
								var q := PhysicsShapeQueryParameters3D.new()
								q.shape = s[0]
								q.collision_mask = 1
								q.transform = (s[1] as Transform3D).translated(x + Vector3.UP * y)
								if not space.intersect_shape(q, 1).is_empty():
									continue
								var b := CharacterBody3D.new()
								b.collision_layer = 0
								b.collision_mask = 1
								b.floor_max_angle = deg_to_rad(Player.Facts.STANDS)
								b.floor_block_on_wall = true
								var cs := CollisionShape3D.new()
								cs.shape = s[0]
								cs.transform = s[1]
								b.add_child(cs)
								b.position = x + Vector3.UP * y
								main.world_root.add_child(b)
								all.append([b, kind, at, role, low, tall])
		print(m, ": ", all.size(), " bodies")
		for f in 100:
			await physics_frame
			for a: Array in all:
				var b: CharacterBody3D = a[0]
				b.velocity = Vector3(0, -0.5 if b.is_on_floor() else b.velocity.y - 20.0 / 60.0, 0)
				b.move_and_slide()
		var bad := {}
		for a: Array in all:
			var b: CharacterBody3D = a[0]
			if b.is_on_floor() and b.velocity.length() < 1.0 and absf(b.global_position.y - (a[2] as Vector3).y - float(a[5])) < 0.4:   # (not what stands beside it)
				var past := _past(b.global_position)
				if past > OVER:
					var key := "%s at %.1v, %s%s" % [a[1], a[2], a[3], " crouched" if a[4] else ""]
					if not bad.has(key) or float(bad[key][0]) < past:
						bad[key] = [past, b.global_position - (a[2] as Vector3), b.get_floor_normal(), int(bad.get(key, [0, 0, 0, 0])[3]) + 1]
			b.queue_free()
		failures += bad.size()
		print("%s  %s: nobody stands in the air by its columns%s" % ["PASS" if bad.is_empty() else "FAIL", m, "" if bad.is_empty() else ": %d do" % bad.size()])
		for k: String in bad:
			print("   ", k, "  %.2f m past the edge, at %.2v from it, floor %.2v, %d of them" % bad[k])
	print("DONE ", failures)
	quit(1 if failures > 0 else 0)
