# Walks and jumps a player's own body (player.gd, by the keys) along the ways a map script wrote down (lava_swamp_cover.gd --routes), as a demon,
# who never pulls himself up on a ledge, and as an angel. Only walking and plain jumps: no skill, no flying. Ways that begin with "demon:" are for
# demons only: an angel, standing or crouched, has to be stopped on them. "crawl:": an angel crouches.
#   godot --headless --fixed-fps 60 --path . -s res://tools/new_maps/try_ways.gd -- --map=res://maps/lava_swamp.json --routes=C:/.../routes.json [--only=pylons] [--role=demon] [--say]
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
var main: Node
var args := {}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null or not main._settings_loaded:
		await process_frame
	main.change_map(args["map"])
	var routes: Array = JSON.parse_string(FileAccess.get_file_as_string(args["routes"]))
	var bad := 0
	for role: String in ([args["role"]] if args.has("role") else ["demon", "angel"]):
		main.role = role
		main.start_practice()
		for i in 60:
			await physics_frame
		for r: Array in routes:
			if args.has("only") and not str(r[0]).contains(args["only"]):
				continue
			for back in ([false, true] if str(r[0]).begins_with("the road") else [false]):
				var pts: Array = r[1].map(func(p: Array): return Vector3(p[0], p[1], p[2]))
				if back:
					pts.reverse()
				var for_demons := str(r[0]).begins_with("demon:")
				var crawl := str(r[0]).begins_with("crawl:")
				for low in ([false, true] if for_demons and role == "angel" else [crawl and role == "angel"]):
					var got: Array = await _walk(pts, low)
					var want: bool = not (for_demons and role == "angel")
					var ok: bool = got[0] == want
					bad += 0 if ok else 1
					print("%s  %s%s: %s%s: %s" % ["ok  " if ok else "BAD ", role, " crouched" if low else "", r[0], " (the other way)" if back else "", got[1]])
	print("%d bad" % bad)
	OS.kill(OS.get_process_id())


# [got to the end, in words]
func _walk(pts: Array, low: bool) -> Array:
	var pl = main.player
	main.time_left = main.HUNT_TIME
	if pl.possessed_type != "":
		pl.unpossess()
	pl.test_input = {"dir": Vector2.ZERO}
	pl.teleport_to(pts[0] + Vector3.UP * 0.1)
	for i in 14:
		await physics_frame
	var pulls := 0
	var jumps := 0
	var was_pull := false
	var highest := 0.0
	for k in range(1, pts.size()):
		var to: Vector3 = pts[k]
		var ticks := 0
		var stuck := 0
		var last: Vector3 = pl.global_position
		while true:
			var off: Vector3 = to - pl.global_position
			var flat := Vector2(off.x, off.z).length()
			if flat < 0.42 and off.y < 0.45 and off.y > -0.75 and pl.is_on_floor():
				break
			ticks += 1
			if ticks > 420:
				pl.test_input = {}
				return [false, "stopped at %s on the way to point %d %s (%d jumps, %d pull-ups)" % [pl.global_position.snapped(Vector3.ONE * 0.01), k, to.snapped(Vector3.ONE * 0.01), jumps, pulls]]
			var dir: Vector3 = pl.move_basis().inverse() * Vector3(off.x, 0, off.z).normalized()
			if not pl.is_on_floor() and Vector2(pl.velocity.x, pl.velocity.z).dot(Vector2(off.x, off.z).normalized()) > flat * 3.2 + 0.6:
				dir = -dir   # (in the air he holds back, as anybody does over a narrow roof)
			var jump := false
			stuck = stuck + 1 if pl.global_position.distance_to(last) < 0.01 else 0
			last = pl.global_position
			if pl.is_on_floor() and not low and ((off.y > 0.4 and flat < 1.9) or (stuck > 12 and off.y > -0.3)):
				jump = true
				jumps += 1
				stuck = 0
			pl.test_input = {"dir": Vector2(dir.x, dir.z) * clampf(flat / 0.9, 0.3, 1.0) if flat > 0.12 else Vector2.ZERO, "jump": jump, "sneak": low}
			if args.has("say") and ticks < 90 and ticks % 4 == 0:
				print("   ", ticks, " ", pl.global_position.snapped(Vector3.ONE * 0.01), " v ", pl.velocity.snapped(Vector3.ONE * 0.1), " floor ", pl.is_on_floor(), " wall ", pl.is_on_wall(), " jump ", jump)
			await physics_frame
			if pl.is_mantling() and not was_pull:
				pulls += 1
			was_pull = pl.is_mantling()
		highest = maxf(highest, pl.global_position.y)
	pl.test_input = {}
	return [true, "there (%d jumps, %d pull-ups, up to %.1f m)" % [jumps, pulls, highest]]
