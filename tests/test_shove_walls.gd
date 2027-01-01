# Shoves every loose prop of the maps we ship about, by the code all of them go by (knock.gd: real props, bots, players and decoys alike), and looks whether
# one ends up in a wall. (Jan 1 2027: an office chair in Take a Number stood half in the wall, a table on Cloud Nine across the cloister's low wall.)
#   godot --headless --fixed-fps 60 -s res://tests/test_shove_walls.gd -- --maps=take_a_number,cloud_nine [--part=0/4] [--seeds=1] [--only=chair] [--every=1] (every way, not one in two) [--most=300] (seconds)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Knock = preload("res://scripts/knock.gd")
const IN := 0.12            # m into a wall: knock.gd lets a falling one have 6 cm of it (TIP_SLACK), one shoved again 8 (DEEPEST), and one that lies askew has a corner further in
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


# The map's pieces its own box stands in sideways by more than IN. (A box on a slope, or a round thing's corner in the ground, is in no wall: only what
# would have to be pushed out level counts.)
func _walls(type: String, xf: Transform3D, skip: Array[RID]) -> Array:
	var size := PropLib.dims(type)
	var b := xf.basis.orthonormalized()
	var up := 0
	for i in 3:
		if absf(b[i].y) > absf(b[up].y):
			up = i
	var inner := size - Vector3.ONE * IN * 2.0
	inner[up] = size[up] - 0.16
	if inner.x <= 0.02 or inner.y <= 0.02 or inner.z <= 0.02:
		return []   # (too thin to say)
	var box := BoxShape3D.new()
	box.size = inner
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(b, xf.origin)
	q.collision_mask = 1
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var out := []
	var left: Array[RID] = skip.duplicate()
	for attempt in 6:
		q.exclude = left
		var info := space.get_rest_info(q)
		if info.is_empty():
			break
		left.append(info["rid"])
		var c := instance_from_id(info["collider_id"])
		if Knock._map_piece(c) and absf((info["normal"] as Vector3).y) < 0.4:
			out.append(c)
	return out


func _run() -> void:
	while main.graphics == null or main.world_root == null:
		await process_frame
	var part: PackedStringArray = str(args.get("part", "0/1")).split("/")
	for m: String in str(args.get("maps", "take_a_number")).split(","):
		var map: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/%s.json" % m)))
		await main.load_map(map)
		main._reset_round_props(int(args.get("seeds", "1")))
		for i in 4:
			await physics_frame
		var bad := {}
		var t0 := Time.get_ticks_msec()
		print("loaded ", m, " ", t0, " ms")
		var tried := 0
		for i in main.props.size():
			var p: Node3D = main.props[i]
			if i % int(part[1]) != int(part[0]) or not is_instance_valid(p):
				continue
			var type := str(p.get_meta("prop_type", ""))
			if PropLib.is_fixed(type) or not PropLib.TYPES.has(type) or PropLib.hangs(type):
				continue
			var skip: Array[RID] = [p.get_rid()]
			var from := Transform3D(p.global_basis.orthonormalized(), p.global_transform * Vector3(0, PropLib.height(type) * 0.5, 0))
			if args.has("only") and not type.contains(str(args["only"])):
				continue
			if not _walls(type, from, skip).is_empty():
				continue   # (it stands in something as the map has it: not ours to say)
			if Time.get_ticks_msec() - t0 > int(args.get("most", "300")) * 1000:
				print("   out of time at prop ", i, " of ", main.props.size())
				break
			for d in range(0, 8, int(args.get("every", "2"))):
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * d / 8.0 + 0.1)
				for push: float in [4.0, 9.0]:
					var at := from.translated(Vector3.UP * float(args.get("up", "0")))   # (--up: let go in the air, over a low wall say)
					for again in 3:
						var out: Array = Knock.tried(main.world_root, p, type, at, way * push)
						tried += 1
						var w := _walls(type, out[0], skip)
						if not w.is_empty():
							var what := str((w[0] as Node).get_meta("kind", "")) + " " + str(main.get_path_to(w[0])).right(60)
							var key := "%d %s" % [i, type]
							if not bad.has(key):
								bad[key] = []
							bad[key].append("way %d push %.0f shove %d: from %.2v to %.2v up %.2v in %s" % [d, push, again + 1, at.origin, out[0].origin, out[0].basis.y, what])
							break
						at = out[0]
		# (one in a thousand may: an odd landing off a shelf, against a ride. Before the fix it was 41 chairs of 3505 shoves.)
		var ok := bad.size() <= tried / 1000
		failures += 0 if ok else 1
		print("%s  %s: %d props of %d shoves end up in a wall" % ["PASS" if ok else "FAIL", m, bad.size(), tried])
		for k: String in bad:
			print("   ", k, "  ", bad[k].size(), "x  ", bad[k][0])
	print("DONE ", failures)
	quit(1 if failures > 0 else 0)
