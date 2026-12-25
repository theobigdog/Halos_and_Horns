# Maps that aren't square (map_edge.gd; Ted, Dec 22): the outline survives checking, saving and loading; one answer to "how
# far past the edge is this" that a square map gives as it always did; walls with no way through, on foot, dashing or
# flying, bays and all; random props, starts, the host's check and the rescue go by the outline.
#   godot --headless --fixed-fps 60 -s res://tests/test_map_edge.gd                    (all of it)
#   ... -- --part=sums | walls | game | creative                                          (one part, to run side by side)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.trim_prefix("--part=")
	if part in ["all", "sums"]:
		_sums()
		_isle()
	if part in ["all", "walls"]:
		await _walls()
	if part in ["all", "game", "creative"]:
		var main: Node = load("res://main.tscn").instantiate()
		root.add_child(main)
		while main.world_root == null or main.player == null:
			await process_frame
		if part != "creative":
			await _game(main)
		if part != "game":
			await _creative(main)
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


# The starter island's own outline is a tool's; this one has its three deep bays too, one of them narrow.
static func bays(n := 180) -> Array:
	var out := []
	for i in n:
		var v := 0.86 + 0.03 * sin(5.0 * TAU * i / n)
		for b: Array in [[67.0, 0.24, 8.5], [122.0, 0.26, 9.5], [251.0, 0.3, 6.0]]:
			var d := rad_to_deg(angle_difference(deg_to_rad(b[0]), TAU * i / n)) / float(b[2])
			v -= float(b[1]) * exp(-0.5 * d * d)
		out.append(v)
	return out


static func map(more := {}) -> Dictionary:
	var m := {"name": "Bays", "size": 30, "ceiling": 14, "outline": bays(), "pieces": [{"type": "angel_spawn", "pos": [0, 0.1, 12]}, {"type": "demon_spawn", "pos": [0, 0.1, -5]}]}
	m.merge(more, true)
	return m


func _sums() -> void:
	# what a map file may hold
	var m := MapData.clean(map())
	check(m["outline"].size() == 180, "a map keeps its outline")
	var text := MapData.to_text(m)
	check(MapData.from_text(text)["outline"] == m["outline"] and MapData.to_text(MapData.from_text(text)) == text and MapData.fingerprint(MapData.from_text(text)) == MapData.fingerprint(m), "...saved, loaded, and sent to someone else, to the last digit")
	var path := "user://maps_headless/edge_test_%d.json" % OS.get_process_id()
	check(MapData.save_file(m, path) and MapData.load_file(path)["outline"] == m["outline"], "...through a file")
	DirAccess.remove_absolute(path)
	check(not MapData.clean({"pieces": []}).has("outline") and not '"outline"' in MapData.to_text({"pieces": []}), "a square map has none, in its file either")
	for bad in [null, 5, "x", [], [1, 1, 1], range(400), [0.8, "a", 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8], [0.8, NAN, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8], {"a": 1}]:
		check(not MapData.clean({"outline": bad, "pieces": []}).has("outline"), "no outline from %s" % str(bad).left(30))
	var rng := RandomNumberGenerator.new()
	for k in 40:
		rng.seed = k
		var wild := []
		for i in rng.randi_range(12, 256):
			wild.append(rng.randf_range(-1.0, 4.0))
		var c := MapEdge.clean_outline(wild)
		check(MapEdge.clean_outline(c) == c, "checking a wild outline twice changes nothing (%d)" % k)
		var e = MapEdge.of({"size": 30.0, "outline": c})
		var inside := true
		for p: Vector2 in e.pts:
			inside = inside and maxf(absf(p.x), absf(p.y)) <= 30.001 and p.length() >= 7.4
		check(inside, "...and it stays inside the square (%d)" % k)
		# pull_in always finds somewhere, and `past` agrees with a plain search of the whole wall
		var good := true
		var same := true
		for j in 30:
			var p := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
			var q: Vector2 = e.pull_in(p, 1.0)
			good = good and e.past(q.x, q.y) <= -0.99
			var near := INF
			for i in e.pts.size():
				near = minf(near, Geometry2D.get_closest_point_to_segment(p, e.pts[i], e.pts[(i + 1) % e.pts.size()]).distance_to(p))
			var d := near * (-1.0 if Geometry2D.is_point_in_polygon(p, e.pts) else 1.0) + MapEdge.FACE
			same = same and absf(d - e.past(p.x, p.y)) < 0.002
			for margin in [-2.5, -0.4, 0.0, 1.5]:
				same = same and (absf(d + margin) < 0.01 or e.within(p.x, p.y, margin) == (d <= -margin))
		check(good, "...pulled in is in (%d)" % k)
		check(same, "...and how far past the edge is the true distance (%d)" % k)
	check(MapData.clean_setting("outline", bays()).size() == 180 and MapData.clean_setting("outline", []) == [], "a builder's edit can carry an outline, or none")
	# square maps, as they were
	var sq = MapEdge.of({"size": 28.0})
	var ok := true
	for j in 200:
		var p := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
		ok = ok and sq.past(p.x, p.y) == maxf(absf(p.x), absf(p.y)) - 28.0 and sq.within(p.x, p.y, -0.4) == (absf(p.x) <= 28.4 and absf(p.y) <= 28.4)
		ok = ok and sq.pull_in(p, 1.0) == Vector2(clampf(p.x, -27.0, 27.0), clampf(p.y, -27.0, 27.0))
	check(ok and not sq.shaped(), "a square map's edge is where it was")
	var no_starts := MapData.clean({"size": 30, "outline": bays(), "pieces": []})
	var e = MapEdge.of(no_starts)
	for p in no_starts["pieces"]:
		check(e.within(p["pos"][0], p["pos"][2], 1.0), "a start made up for a map without one is inside (%s)" % str(p["pos"]))


# The ash daylight scenery round an outline.
func _isle() -> void:
	var Graphics = load("res://scripts/graphics.gd")
	var Backdrop = load("res://scripts/backdrop.gd")
	var was: int = Graphics.quality
	var e = MapEdge.of(MapData.clean(map({"size": 42})))
	for q in [0, 2]:
		Graphics.quality = q
		var n: Node3D = Backdrop.make("ash_day", 42.0, "Isle", 0.0, Color("6b625e"), e)
		for part in ["River", "Rim", "Banks", "Rocks", "BankGrass", "IsleFloor", "Ground"]:
			check(n.has_node(part), "the island has its %s (quality %d)" % [part, q])
		check(n.find_children("*", "CollisionObject3D", true, false).is_empty(), "...looks only")
		var poke := 0
		var where := {}
		for part in ["Ground", "Slabs", "Towers", "Stumps", "River", "Banks"]:
			for v: Vector3 in n.get_node(part).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.y > 0.12 and e.past(v.x, v.z) < MapEdge.FACE - 0.08:
					poke += 1
					where[part] = where.get(part, 0) + 1
		for mi: MeshInstance3D in n.get_node("Rocks").get_children():
			for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var w := mi.transform * v
				if w.y > 0.14 and e.past(w.x, w.z) < MapEdge.FACE - 0.08:
					poke += 1
					where["Rocks"] = where.get("Rocks", 0) + 1
		check(poke == 0, "...nothing of it stands on the play area (%s)" % where)
		n.free()
		var land: Node3D = Backdrop.make("ash_day", 42.0, "Isle", 43.5, Color("6b625e"), e)
		check(not land.has_node("River") and land.has_node("GroundJoin"), "...on hills it is the square scenery")
		land.free()
	Graphics.quality = was


# Bodies pushed at the wall all round: a person's shape on foot, dashing, and flying, and sliding along it.
func _walls() -> void:
	var e = MapEdge.of(MapData.clean(map()))
	var world := Node3D.new()
	root.add_child(world)
	for w: Node in e.walls(-1.0, 4.0) + e.walls(4.0, 20.0):
		world.add_child(w)
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = BoxShape3D.new()
	gs.shape.size = Vector3(90, 1, 90)
	ground.add_child(gs)
	ground.position.y = -0.5
	world.add_child(ground)
	var who := []
	for i in 240:   # [body, its push]: every 3 degrees, on foot (6 m/s), dashing (30), and flying at two heights
		var b := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = CapsuleShape3D.new()
		cs.shape.radius = 0.35
		cs.shape.height = 1.7
		cs.position.y = 0.85
		b.add_child(cs)
		b.collision_layer = 0
		var way := Vector2.from_angle(TAU * i / 240.0)
		var kind := i % 4
		world.add_child(b)
		b.global_position = Vector3(way.x * 6.0, [0.02, 0.02, 5.0, 12.0][kind], way.y * 6.0)
		if kind >= 2:
			b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		who.append([b, Vector3(way.x, 0, way.y) * [6.0, 30.0, 9.0, 30.0][kind]])
	await physics_frame
	var worst := -99.0
	var touched := 0
	for f in 420:
		await physics_frame
		for w: Array in who:
			var b: CharacterBody3D = w[0]
			b.velocity = w[1]
			if f > 240:   # (then along the wall, leaning on it)
				b.velocity = w[1].rotated(Vector3.UP, 1.1)
			b.move_and_slide()
			var d: float = e.past(b.global_position.x, b.global_position.z)
			worst = maxf(worst, d)
			touched += 1 if d > 0.05 else 0
	check(worst < MapEdge.FACE - 0.3, "nobody gets into the wall, on foot, dashing or flying (the furthest %.2f m past the line)" % worst)
	check(touched > 20000, "...and they were at it (%d)" % touched)
	# sliding: along the outside of a bend nobody is stopped dead
	var b: CharacterBody3D = who[0][0]
	var a := 0.0
	var turned := 0.0
	var stuck := 0
	var row := 0
	b.global_position = Vector3(e.pull_in(e.pts[0], 0.5).x, 0.02, 0)
	for f in 3600:
		await physics_frame
		var p := Vector2(b.global_position.x, b.global_position.z)
		var inn: Vector2 = e.inward(p.x, p.y)
		var along := inn.orthogonal()
		if along.dot(p.orthogonal()) < 0.0:
			along = -along
		var go := (along - inn * 0.6).normalized() * 12.0
		b.velocity = Vector3(go.x, 0, go.y)
		b.move_and_slide()
		var now := Vector2(b.global_position.x, b.global_position.z)
		row = row + 1 if now.distance_to(p) < 0.03 else 0
		stuck = maxi(stuck, row)
		turned += absf(angle_difference(p.angle(), now.angle()))
		if turned > TAU:
			break
	check(turned > TAU and stuck < 4, "leaning on the wall, a body slides all the way round (%.0f degrees, held up %d ticks at most)" % [rad_to_deg(turned), stuck])
	# rays straight through every joint
	var space := root.get_world_3d().direct_space_state
	var gaps := 0
	for p: Vector2 in e.pts:
		for y in [-0.5, 0.1, 3.99, 4.01, 19.0]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y, p.y) * Vector3(0.9, 1, 0.9), Vector3(p.x, y, p.y) * Vector3(1.2, 1, 1.2))
			gaps += 1 if space.intersect_ray(q).is_empty() else 0
	check(gaps == 0, "no gap at any joint, from under the ground up (%d)" % gaps)
	world.free()


func _game(main: Node) -> void:
	main.load_map(map({"random_props": 60}))
	var e = main.EDGE
	check(e.shaped() and main.MAP_HALF == 30.0, "the game goes by the map's outline")
	# a bay: well inside the square, out past the wall
	var bay := Vector2.from_angle(deg_to_rad(122.0)) * 23.0
	check(maxf(absf(bay.x), absf(bay.y)) < 25.0 and e.past(bay.x, bay.y) > 2.5, "(the middle of a bay is inside the square: %s, %.1f m past the wall)" % [bay, e.past(bay.x, bay.y)])
	check(main.lost_at(Vector3(bay.x, 0.5, bay.y)) and not main.lost_at(Vector3(0, 0.1, 5)), "someone out in a bay is lost; someone on the map isn't")
	var Net = main.net
	var host: Object = Net if Net != null else load("res://scripts/net_game.gd").new()
	if Net == null:
		host.main = main
	var right := true
	for i in e.pts.size():
		var p: Vector2 = e.pts[i]
		var inn: Vector2 = e.inward(p.x, p.y)
		right = right and host._in_bounds(Vector3(p.x + inn.x * 0.35, 1.0, p.y + inn.y * 0.35)) and not host._in_bounds(Vector3(p.x - inn.x * 0.6, 1.0, p.y - inn.y * 0.6))
	check(right, "the host takes a spot just inside the wall and refuses one just outside, all round")
	if Net == null:
		host.free()
	main.start_practice()
	for f in 5:
		await physics_frame
	var out := 0
	for prop in main.props:
		if is_instance_valid(prop) and not e.within(prop.global_position.x, prop.global_position.z, 0.9):
			out += 1
	check(main.props.size() >= 40 and out == 0, "%d random props, none past the edge (%d)" % [main.props.size(), out])
	for role in ["angel", "demon"]:
		for i in 8:
			var s: Vector3 = main.spawn_point(role, i)
			check(e.within(s.x, s.z, 0.45), "%s start %d is inside" % [role, i])
	main.ANGEL_SPAWN = Vector3(bay.x, 0.1, bay.y)   # (one put out there in Creative)
	var s: Vector3 = main.spawn_point("angel", 3)
	check(e.within(s.x, s.z, 0.45), "a start placed in the lava still starts you on the map")
	main.player.global_position = Vector3(bay.x, 0.6, bay.y)
	for f in 10:
		await physics_frame
		await process_frame
	var p: Vector3 = main.player.global_position
	check(e.within(p.x, p.z, 0.0), "whoever is out in a bay is put back (%s)" % p.snapped(Vector3.ONE * 0.1))
	# the player's own body, run, dashed and flown at the wall every 12 degrees
	for prop in main.props:   # (a random prop on one of those spots would stop them short: nothing solid but the wall)
		if is_instance_valid(prop):
			prop.collision_layer = 0
	main.ANGEL_SPAWN = Vector3(0, 0.1, 12)
	var pl = main.player
	pl.loadout["demon"] = ["fly"] + pl.loadout["demon"].slice(1)
	var worst := -99.0
	var least := 99.0
	var lost := 0
	for i in 30:
		for how in ["run", "dash", "fly"]:
			var way := Vector2.from_angle(TAU * i / 30.0)
			var from: Vector2 = e.pull_in(way * 29.0, 1.6)
			pl.role = "demon" if how == "fly" else "angel"
			pl.teleport_to(Vector3(from.x, 6.0 if how == "fly" else 0.1, from.y))
			var to: Vector2 = -e.inward(from.x, from.y)
			pl.rotation.y = atan2(-to.x, -to.y)
			pl.hatred = pl.HATRED_MAX
			pl.test_input = {"dir": Vector2(0, -1), "run": true, "fly": how == "fly"}
			if how == "dash":
				pl._dash_dir = Vector3(to.x, 0.0, to.y)
				pl._dash_time = 0.3
			var far := -99.0
			for f in 45:
				await physics_frame
				var at: Vector3 = pl.global_position
				far = maxf(far, e.past(at.x, at.z))
				lost += 1 if main.lost_at(at) else 0
			worst = maxf(worst, far)
			least = minf(least, far)
	pl.test_input = {}
	pl.role = main.role
	check(worst < MapEdge.FACE - 0.25 and least > -0.6 and lost == 0, "the player runs, dashes and flies up to the wall and no further, all round (%.2f to %.2f m past the line)" % [least, worst])
	# a ball kicked hard into a bay
	var b := Vector2.from_angle(deg_to_rad(122.0)) * 14.0
	main._spawn_prop("sport_beachball", Vector3(b.x, 0.0, b.y), Vector3.ZERO)
	var ball: Node3D = main.props[main.props.size() - 1]
	main.knock_prop(ball.get_meta("prop_index"), Vector3(b.x, 1.5, b.y).normalized() * 9.0)
	var ball_far := -99.0
	for f in 500:
		await physics_frame
		ball_far = maxf(ball_far, e.past(ball.global_position.x, ball.global_position.z))
	check(ball_far > -3.0 and ball_far <= 0.05, "a ball kicked at a bay comes back off it (%.2f)" % ball_far)
	# a prop set down in the wall is brought in
	var settle = load("res://scripts/prop_settle.gd").new(root.get_world_3d(), self)
	settle.edge = main.MAP_HALF + 0.5
	settle.outline = e
	var box := {"points": [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]}
	var in_all := true
	for i in 60:
		var q: Vector2 = Vector2.from_angle(TAU * i / 60.0) * (e.pts[i * 3].length() + 0.2)
		var got: Transform3D = settle._inward(box, Transform3D(Basis(Vector3.UP, i), Vector3(q.x, 0, q.y)))
		for v: Vector3 in box["points"]:
			var w := got * v
			in_all = in_all and e.past(w.x, w.z) < MapEdge.FACE + 0.006
		in_all = in_all and settle._inward(box, got) == got
	check(in_all, "a prop standing in the wall is brought in off it, all of it, once")
	# another scenery: the floor goes on under the outline, and the wall is there
	for kind in ["none", "hills", "ash_day"]:
		main.load_map(map({"backdrop": kind}))
		var walls: int = main.world_root.get_children().filter(func(c): return c is StaticBody3D and c.get_child_count() == 12).size()
		check(walls == 30 and main.world_root.has_node("Backdrop") and (main.world_root.get_node("Backdrop").has_node("River") == (kind == "ash_day")), "it plays with the scenery %s" % kind)
	main.load_map({"name": "Square", "size": 28, "pieces": []})
	check(not main.EDGE.shaped() and main._barrier.get_child_count() == 4, "a square map after it is square again")


func _creative(main: Node) -> void:
	main._editor_map = MapData.clean(map({"backdrop": "ash_day"}))
	main.open_editor()
	await process_frame
	var ed = main.editor
	var was: Array = MapData.clean(map())["outline"]
	check(ed.active() and ed.map.get("outline", []) == was and main.EDGE.shaped(), "Creative opens a map with its outline")
	check(main.world_root.has_node("EdgeLine"), "...and shows where the edge runs")
	ed.set_setting("size", 36.0)
	check(ed.map["outline"] == was and absf(main.EDGE.pts[0].x - was[0] * 36.0) < 0.001, "a bigger Size makes the same shape bigger")
	ed.set_setting("outline", [])
	check(not ed.map.has("outline") and not main.EDGE.shaped() and not main.world_root.has_node("EdgeLine"), "(taken away, it is square)")
	ed.undo()
	check(ed.map.get("outline", []) == was and main.EDGE.shaped(), "...and Undo brings it back")
	check(MapData.from_text(MapData.to_text(ed.map))["outline"] == was, "a save keeps it")
	check(ed._shared_view(ed.map)["settings"]["outline"] == was, "someone building along gets it")
	ed._synced = ed._shared_view(ed.map)
	ed.apply_remote([{"o": "set", "k": "outline", "v": []}])
	check(not ed.map.has("outline") and not main.EDGE.shaped(), "...and a change to it from them")
	ed.apply_remote([{"o": "set", "k": "outline", "v": was}])
	check(ed.map.get("outline", []) == was and main.EDGE.shaped(), "...both ways")
