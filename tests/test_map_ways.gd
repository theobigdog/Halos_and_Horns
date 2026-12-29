# Ways through three finished maps that have to stay open for both teams, walked and ridden by the real player (Dec 28). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_map_ways.gd
# - Halo Works, Lost & Found: whoever rides a conveyor belt standing up goes through every wall it runs through, wherever on it they stand.
#   But for belt 3 of Halo Works: a demon who crouches in the middle of a lane rides through its small openings, an angel never does.
# - Lost & Found: the giant scarf on Mount Sock is walked up from the floor to the top, and one stands still on it.
# - The Last Resort: off the slide's platform, down the chute, over the pool's rim and into the water; nothing of the slide is in the pool.
# The clock is the test's own, as in test_movers.gd.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Rides = preload("res://scripts/rides.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Unstick = preload("res://scripts/unstick.gd")
const DT := 1.0 / 60.0
const BESIDE := [-0.7, 0.0, 0.7]     # m off the belt's middle: as far out as one stands on it
const WALL_3 := 8.0                  # z of the wall belt 3 of Halo Works goes through

var main: Node
var player
var failures := 0
var clock := 1766700000.0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func step(n := 1) -> void:
	for i in n:
		clock += DT
		Rides.preview_time = clock
		await physics_frame


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	var maps := ["halo_works", "lost_and_found", "last_resort"]
	if OS.get_environment("MAPS") != "":
		maps = Array(OS.get_environment("MAPS").split(","))
	for m: String in maps:
		main.load_map(MapData.load_file("res://maps/%s.json" % m))
		for role: String in ["angel", "demon"]:
			await _round(role)
			if m != "last_resort":
				await _belts(m, role)
			if m == "lost_and_found":
				await _scarf(role)
			if m == "last_resort":
				await _slide(role)
	if "last_resort" in maps:
		_apart()
	Rides.preview_time = -1.0
	print("test_map_ways: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# A round of practice, the hunt on, with nobody to end it.
func _round(role: String) -> void:
	main.role = role
	main.start_practice()
	await step(5)
	main.role = role
	main.start_round()
	await step(6)
	main.time_left = 100000.0
	main._belts_in = INF
	player = main.player
	player.frozen = false
	# (the loose things are in the way of a walk by chance, not by the map: off with them)
	for p in main.props:
		if is_instance_valid(p):
			p.global_position += Vector3(0, -400, 0)


func _put(at: Vector3) -> void:
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.teleport_to(at)
	player.global_position = at


# One step on the way to `to`, as somebody walks who looks where they are going. (The practice's others would stun, scare or burn us.)
func _toward(to: Vector3, run := false) -> void:
	player.stunned = 0.0
	player.feared = 0.0
	player.burning = 0.0
	player.frozen = false
	var w: Vector3 = to - player.global_position
	var l: Vector3 = player.move_basis().inverse() * Vector3(w.x, 0.0, w.z)
	player.test_input = {"dir": Vector2(l.x, l.z).normalized(), "run": run}
	await step()


# ---------------------------------------------------------------- the belts

func _belts(m: String, role: String) -> void:
	var gates := []      # every wall piece with room for a belt in it: [where, its yaw]
	var small := []      # ...and the ones for demons only
	for p: Dictionary in main.map_data["pieces"]:
		if p.get("kind", "") in ["hw_belt", "hw_belt_low", "lf_beltgate"]:
			gates.append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(MapData.vec(p.get("rot", [0, 0, 0])).y))), MapData.vec(p["pos"])))
			if p["kind"] == "hw_belt_low":
				small.append(gates[-1])
	var seen := 0
	var worst := 0.0
	var bad := []
	var low_ones := 0
	var h: float = Bodies.height_for(role)
	for r: Node3D in get_nodes_in_group("rides"):
		if not r.get("path") or not is_instance_valid(r._frame) or not r.path.has_method("loop"):
			continue
		var loop: float = r.path.loop()
		var through := []      # the s where it goes through a wall (two walls back to back are one)
		var tight := []        # ...and of these the small ones
		for g: Transform3D in gates:
			var was := 0.0
			for i in int(loop / 0.05) + 1:
				var q: Vector3 = g.affine_inverse() * (r._frame.global_transform * (r.path.at(i * 0.05, 0.0, r.path.top) as Vector3))
				if i > 0 and signf(q.z) != signf(was) and absf(q.x) < 3.2 and absf(q.y) < 2.0 and not through.any(func(o): return absf(o - i * 0.05) < 0.6):
					through.append(i * 0.05)
					if g in small:
						tight.append(i * 0.05)
				was = q.z
		for s: float in through:
			if s in tight:
				low_ones += 1
				await _small(role, r, s)
				continue
			seen += 1
			for d: float in BESIDE:
				_put(r._frame.global_transform * (r.path.at(s - 1.6, d, r.path.top + 0.03) as Vector3))
				await step(12)
				var from: Vector2 = r.path.along(r._frame.global_transform.affine_inverse() * player.global_position)
				var gone := 0.0
				var side := 0.0
				var low := false
				var last := from.x
				for i in 900:
					await step()
					var now: Vector2 = r.path.along(r._frame.global_transform.affine_inverse() * player.global_position)
					gone += wrapf(now.x - last, -loop * 0.5, loop * 0.5)
					last = now.x
					side = maxf(side, absf(now.y - from.y))
					low = low or player.crouched
					if absf(gone) > 3.4:
						break
				worst = maxf(worst, side)
				if absf(gone) < 3.3 or side > 0.03 or low:
					bad.append("%s at %.1f, %.2f off the middle: went %.2f m, pushed %.2f aside%s" % [r.name, s, d, gone, side, ", crouched" if low else ""])
	check(seen >= (4 if m == "halo_works" else 2) and low_ones == (2 if m == "halo_works" else 0), "%s: the belts go through %d walls in all, and %d times through a small opening" % [m, seen, low_ones])
	check(bad.is_empty(), "%s: %s of %.1f m rides through every one of them standing, at %d places across the belt (pushed aside %.3f m at most) %s" % [m, "an " + role if role == "angel" else "a " + role, h, BESIDE.size(), worst, bad.slice(0, 6)])


# The small openings of belt 3 (Ted, Dec 28: "keep one just demon-sized"), in the middle of the lane, standing and crouched. Whoever doesn't
# get through is held up in front of it, or slid off the belt on their own side: never in the wall.
func _small(role: String, r: Node3D, s: float) -> void:
	for low: bool in [false, true]:
		_put(r._frame.global_transform * (r.path.at(s - 1.6, 0.0, r.path.top + 0.03) as Vector3))
		player.test_input = {"sneak": low}
		await step(12)
		var side: float = signf(player.global_position.z - WALL_3)
		var over := false
		var deep := 0.0
		for i in 420:
			await step()
			over = over or signf(player.global_position.z - WALL_3) != side and absf(player.global_position.z - WALL_3) > 1.0
			if over:
				break
			if i % 5 == 0:
				deep = maxf(deep, _deep_in_a_wall())
		var how := "%s %s, at %.1f" % [role, "crouched" if low else "standing", s]
		if role == "angel":
			check(not over, "the small opening of belt 3 keeps out an " + how)
		elif low:
			check(over, "the small opening of belt 3 lets through a " + how)
		check(deep <= 0.01, "...and is never in its wall: %s (%.0f mm at most)" % [how, deep * 1000.0])
	player.test_input = {}



# How deep they are in a building piece (m): the least their body has to be slimmed by to be free of it. (Goods that ride on behind somebody the
# wall holds up go through them, as they should.)
func _deep_in_a_wall() -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.transform = player.shape_node.global_transform
	q.collision_mask = 1
	q.exclude = player._not_us()
	for by: float in [0.0, 0.002, 0.005, 0.01, 0.02, 0.03, 0.05, 0.08, 0.12]:
		q.shape = Unstick._slimmer(player.shape_node.shape, by)
		var in_it := false
		for hit in player.get_world_3d().direct_space_state.intersect_shape(q, 16):
			var it: Node = hit["collider"]
			if not it is AnimatableBody3D and not it.is_in_group("prop") and absf(player.global_position.z - WALL_3) < 1.0:
				in_it = true
		if not in_it:
			return by
	return 0.2


# ---------------------------------------------------------------- the scarf

func _scarf(role: String) -> void:
	for x: float in [-0.5, -0.35, -0.15, 0.0, 0.2, 0.35, 0.5]:   # (the heap's solid stopped a demon dead at -0.35, walking, and at 0.35, running)
		for run: bool in [false, true]:
			_put(Vector3(x, 0.15, 10.4))
			await step(20)
			var top := 0.0
			var back := 0.0
			var secs := -1.0
			for i in 60 * 12:
				await _toward(Vector3(x, 0.0, player.global_position.z - 1.0), run)
				back = maxf(back, top - player.global_position.y)
				top = maxf(top, player.global_position.y)
				if top > 7.9:
					secs = i * DT
					break
			check(secs > 0.0 and back < 0.12, "a%s walks%s up the scarf from the floor to the top, %.2f m beside its middle (%.1f m up, %s, slid back %.2f m; at %s)" % [
				"n angel" if role == "angel" else " demon", ", running," if run else "", x, top, "%.1f s" % secs if secs > 0.0 else "never there", back, player.global_position])
	# half way: letting go, one stands
	_put(Vector3(0, 0.15, 10.4))
	await step(20)
	for i in 60 * 6:
		await _toward(Vector3(0, 0, player.global_position.z - 1.0), true)
		if player.global_position.y > 4.0:
			break
	player.test_input = {}
	await step(30)
	var at: Vector3 = player.global_position
	await step(120)
	check(at.y > 3.5 and at.distance_to(player.global_position) < 0.05, "...and stands still half way up it (%.2f m up, moved %.3f m in 2 s)" % [at.y, at.distance_to(player.global_position)])


# ---------------------------------------------------------------- the slide

func _piece(kind: String) -> Transform3D:
	for p: Dictionary in main.map_data["pieces"]:
		if p.get("kind", "") == kind:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(float(MapData.vec(p.get("rot", [0, 0, 0])).y))), MapData.vec(p["pos"]))
	return Transform3D()


func _slide(role: String) -> void:
	var sl := _piece("slide")
	var pool := _piece("resort_pool")
	_put(sl * Vector3(0, 1.65, -0.9))
	await step(20)
	check(absf((sl.affine_inverse() * player.global_position).y - 1.6) < 0.05, "%s stands on the slide's platform" % role)
	var off := 0.0
	var secs := -1.0
	for i in 60 * 8:
		await _toward(sl * Vector3(0, 0, 4.0))
		var l: Vector3 = sl.affine_inverse() * player.global_position
		if l.z < 2.4:
			off = maxf(off, absf(l.x))
		var q: Vector3 = pool.affine_inverse() * player.global_position
		if q.y < 0.15:
			secs = i * DT
			break
	player.test_input = {}
	var q: Vector3 = pool.affine_inverse() * player.global_position
	check(secs > 0.0 and Vector2(q.x / 4.85, q.z / 2.6).length() < 1.0 and off < 0.3, "...goes down it into the pool in %.1f s (in the water at %.2f, %.2f of it; %.2f m off the chute's middle at most)" % [secs, q.x, q.z, off])


# Nothing the slide is made of is inside anything the pool is made of: every triangle of the one against the solids of the other, and the
# chute against the bars as they are drawn.
func _apart() -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var sl := _piece("slide")
	var pool := _piece("resort_pool")
	var seg := []       # the slide's edges, in the pool's space
	var a: Node3D = HB.make("slide", 1)
	var b: Node3D = HB.make("resort_pool", 0)
	var to := pool.affine_inverse() * sl
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		var f := mi.mesh.get_faces()
		for i in f.size():
			f[i] = to * f[i]
		seg.append(f)
	var hits := 0
	var tris := []
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var box := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])
			if box.position.x < -3.0:
				tris.append([f[i], f[i + 1], f[i + 2], box.grow(0.001)])
	for f: PackedVector3Array in seg:
		for i in range(0, f.size(), 3):
			var box := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2]).grow(0.001)
			if box.end.x < -5.7:
				continue
			for t: Array in tris:
				if not box.intersects(t[3]):
					continue
				for e in 3:
					if Geometry3D.segment_intersects_triangle(f[i + e], f[i + (e + 1) % 3], t[0], t[1], t[2]) != null or Geometry3D.segment_intersects_triangle(t[e], t[(e + 1) % 3], f[i], f[i + 1], f[i + 2]) != null:
						hits += 1
						break
	check(hits == 0, "the slide and the pool with its bars are nowhere in each other (%d triangles cross)" % hits)
	a.free()
	b.free()
