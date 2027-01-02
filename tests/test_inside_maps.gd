# On every built-in map: a power-up comes to lie where one can get it, and nobody gets onto the roof of a hall that is shut all round, or stays
# there (Ted, Jan 1 2027: one lay outside the border, and somebody teleported onto the roof of Well Done and was never brought back).
#   godot --headless --fixed-fps 60 -s res://tests/test_inside_maps.gd [-- --maps=well_done,playground]
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const HallLids = preload("res://scripts/hall_lids.gd")
const NetGame = preload("res://scripts/net_game.gd")
const SHUT := ["undercroft", "day_care", "well_done", "do_not_touch", "take_a_number", "halo_works", "choir_practice", "lost_and_found"]

var main: Node
var net: Node
var passed := 0
var failures := 0


# The host, without a line to anybody.
class Host extends "res://scripts/net_game.gd":
	var clock := 1000.0
	var put := Vector3.INF
	func now() -> float:
		return clock
	func teleport_player(_id: int, dest: Vector3) -> void:
		put = dest


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(27)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(5)
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			only = Array(a.trim_prefix("--maps=").split(","))
	net = Host.new()
	net.main = main
	net.is_host = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	for path: String in MapData.BUILT_IN:
		var file := path.get_file().get_basename()
		if only.is_empty() or file in only:
			await _map(path, file)
	print("%d passed, %d failed" % [passed, failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _map(path: String, file: String) -> void:
	await main.load_map(MapData.load_file(path), path)
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(2)
	if main.state == main.State.HIDING:
		main.time_left = 0.0
	await frames(5)
	main.time_left = 100000.0
	var lid = main.hall_lid()
	check((lid != null) == (file in SHUT), "%s: %s" % [file, "shut all round, its height is known" if file in SHUT else "open, so no roof is out of bounds"])
	var people := _people(lid)
	_powerups(file, people, lid)
	if lid == null:
		return
	var off: Array = people.filter(func(p): return lid.outside(p) or not net._in_bounds(p))
	var props: Array = main.props.filter(func(q): return is_instance_valid(q) and lid.outside(q.global_position))
	check(off.is_empty() and props.is_empty(), "%s: nobody who stands inside is taken for outside, and no prop is (%d spots, %d props) %s" % [file, people.size(), main.props.size(), off.slice(0, 3) + props.slice(0, 3).map(func(q): return [q.name, q.global_position])])
	_teleports(file, people, lid)
	await _brought_back(file, lid)


# Where people stand: the starts, beside the props, and all along the edge.
func _people(lid) -> Array:
	var out := []
	for i in 4:
		out.append(main.spawn_point("angel", i))
		out.append(main.spawn_point("demon", i))
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var tall := CapsuleShape3D.new()
	tall.radius = 0.35
	tall.height = 1.7
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = tall
	ask.collision_mask = 1
	var at := []
	for i in 48:
		var far: Vector2 = Vector2.from_angle(i * TAU / 48.0) * 200.0
		at.append(main.EDGE.pull_in(far, 0.5))
	for i in range(0, main.props.size(), maxi(main.props.size() / 40, 1)):
		if is_instance_valid(main.props[i]):
			var q: Vector3 = main.props[i].global_position
			at.append(Vector2(q.x, q.z) + Vector2.from_angle(i) * 1.2)
	for q: Vector2 in at:
		if lid != null:
			q = lid.pull_in(q, Vector2(out[0].x, out[0].z))
		if not main.EDGE.within(q.x, q.y, 0.3):
			continue
		var on: Vector3 = main.ground_below(Vector3(q.x, minf(main.ground_height(q) + 2.5, lid.top(q.x, q.y) if lid != null else INF), q.y), [])
		ask.transform.origin = on + Vector3.UP * 0.92
		if space.intersect_shape(ask, 1).is_empty() and (lid == null or lid.inside(on)):
			out.append(on + Vector3.UP * 0.02)
	return out


func _powerups(file: String, people: Array, lid) -> void:
	var pu = main.powerups
	pu._auth.clear()
	var bad := []
	var before := 0
	var n := 0
	for who: Vector3 in people:
		for i in 6:
			n += 1
			var old := who + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 5.0)   # (as it was)
			before += int(not main.EDGE.within(old.x, old.z, 0.0))
			var at: Vector3 = pu._beside(who)
			if at != who and (not main.EDGE.within(at.x, at.z, 0.9) or absf(at.y - who.y) > 1.3 or not main._ray(who + Vector3.UP * 0.9, Vector3(at.x, who.y + 0.9, at.z), [main.player]).is_empty()):
				bad.append([who, at])
			pu._drop("angel", "heal", at if i % 2 == 0 else who)
			# (it hangs a metre over what it lies on. Pulled in from the very edge it may come down lower: one can jump after it)
			var lies: Vector3 = pu._auth[pu._counter]["pos"]
			if not main.EDGE.within(lies.x, lies.z, -0.01) or lies.y - who.y > 2.3 or i % 2 == 0 and lies.y - who.y < -2.0 or lid != null and not lid.inside(lies - Vector3.UP * pu.REST_HEIGHT):
				bad.append([who, lies])
			pu._remove(pu._counter, false)
	check(bad.is_empty(), "%s: %d power-ups from %d spots, all within reach (as it was, %d would have been past the edge) %s" % [file, n, people.size(), before, bad.slice(0, 3)])


func _roofs(lid) -> Array:
	var out := []
	for i in 400:
		var half: float = main.map_data["size"]
		var q := Vector2(randf_range(-half, half), randf_range(-half, half))
		if not main.EDGE.within(q.x, q.y, 0.8):
			continue
		var on: Vector3 = main.ground_below(Vector3(q.x, main.CEILING - 0.3, q.y), [])
		if lid.outside(on):
			out.append(on)
	return out


func _teleports(file: String, people: Array, lid) -> void:
	var out := []
	var went := 0
	var n := 0
	var roofs := _roofs(lid)
	for from: Vector3 in people:
		main.player.teleport_to(from)
		for i in 12:
			var way := Vector3.FORWARD.rotated(Vector3.RIGHT, randf_range(-0.3, 1.4)).rotated(Vector3.UP, randf() * TAU)
			var hit: Dictionary = main._ray(from + Vector3.UP, from + Vector3.UP + way * 20.0, [main.player])
			var aim: Vector3 = hit["position"] if not hit.is_empty() else from + way * 20.0
			if hit.is_empty() or i % 3 == 0:
				aim.y = main.CEILING + 1.0   # (too far: set high up)
			var to: Vector3 = main.teleport_dest(from, aim)
			n += 1
			if to != Vector3.INF:
				went += 1
				if lid.outside(to) or not lid.inside(to) or not net._in_bounds(to):
					out.append([from, aim, to])
		for r: Vector3 in roofs.filter(func(r): return Vector2(r.x - from.x, r.z - from.z).length() < 20.0).slice(0, 6):   # (what a cheater's game says)
			var to: Vector3 = main.teleport_dest(from, r, main.player, true)
			n += 1
			if to != Vector3.INF and (lid.outside(to) or not lid.inside(to)):
				out.append(["told", from, r, to])
	check(out.is_empty() and went > n / 3, "%s: %d Teleports, aimed anywhere and told to be on the roof: %d came somewhere, none outside the hall %s" % [file, n, went, out.slice(0, 3)])


func _brought_back(file: String, lid) -> void:
	var roofs := _roofs(lid)
	if roofs.is_empty():
		check(false, "%s: no roof found to stand on" % file)
		return
	var stayed := []
	for r: Vector3 in roofs.slice(0, 5):
		main.player.teleport_to(r + Vector3.UP * 0.05)
		await frames(20)
		if lid.outside(main.player.global_position):
			stayed.append([r, main.player.global_position])
	check(stayed.is_empty(), "%s: who gets onto the roof is back at the start at once, in their own game %s" % [file, stayed])
	# the host: a guest's report from up there doesn't count
	net.phase = "hunting"
	net.any_copy = true
	var start: Vector3 = main.spawn_point("demon", 0)
	var rec: Dictionary = net._new_record("Test")
	rec["role"] = "demon"
	if net.has_method("_new_body"):
		net._new_body(rec)
	rec["in_round"] = true
	net._reset_round_mirrors(rec)
	net._place(rec, start)
	net.peers = {0: rec}
	net.cheat_log.clear()
	net.clock += 5.0
	for i in 60:
		net.clock += 1.0 / 30.0
		net.c_state(start if i < 30 else roofs[0], 0.0, "", false)
	check(not lid.outside(rec["valid_pos"]), "%s: for the host they never were up there" % file)
	rec["valid_pos"] = roofs[0]   # (however they came there)
	net.put = Vector3.INF
	for i in 30:
		net.clock += 1.0 / 30.0
		net.c_state(roofs[0] + Vector3(0.0, 0.0, 0.01 * i), 0.0, "", false)
	check(net.put != Vector3.INF and not lid.outside(net.put), "%s: ...and the host puts one who is there back at the start" % file)
	net.peers = {}
