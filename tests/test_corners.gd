# Edgings and world borders that turn corners (Ted, Dec 21): straight as before, mitered or curved, changed over while
# one piece is being pulled.
#   godot --headless -s res://tests/test_corners.gd
# run_bend.gd (the shape, the solid blocks, bending what was built straight), the keys a map keeps ("bend", "cut"),
# nobody slipping through or catching on a joint, and Creative's pull (editor_run.gd).
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const RunBend = preload("res://scripts/run_bend.gd")
const EditorRun = preload("res://scripts/editor_run.gd")

var main: Node
var ed
var failures := 0


func _initialize() -> void:
	seed(20261221)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func look(kind: String) -> int:
	return GroundBlock.KINDS.keys().find(kind)


func ground(kind: String, size: Vector3, more := {}) -> Dictionary:
	var p := {"type": "ground", "look": look(kind), "pos": [0, 0, 0], "size": [size.x, size.y, size.z]}
	p.merge(more, true)
	return p


func xf(p: Dictionary) -> Transform3D:
	return Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))


# The two corners of an end, on the ground.
func corners(p: Dictionary, side: int) -> Array:
	var secs := RunBend.of(p)
	var s: Array = secs[-1] if side > 0 else secs[0]
	var h := float(p["size"][2]) * 0.5
	var a: Vector2 = s[1] + s[2] * h
	var b: Vector2 = s[1] - s[2] * h
	return [xf(p) * Vector3(a.x, 0, a.y), xf(p) * Vector3(b.x, 0, b.y)]


# How far apart the nearest ends of two pieces are: 0 is one seam, whole faces shared.
func gap(p: Dictionary, q: Dictionary) -> float:
	var best := INF
	for i in [-1, 1]:
		for j in [-1, 1]:
			var a := corners(p, i)
			var b := corners(q, j)
			best = minf(best, minf(maxf(a[0].distance_to(b[0]), a[1].distance_to(b[1])), maxf(a[0].distance_to(b[1]), a[1].distance_to(b[0]))))
	return best


func _run() -> void:
	await frames(5)
	_shape()
	_maps()
	_built()
	await _solid()
	await _editor()
	_grouping()
	_curbs()
	print("%s: %d failure(s)" % ["ALL PASS" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- the shape itself ----

func _shape() -> void:
	var secs := RunBend.sections(PI, 0.4, 90.0)
	check(secs.size() == 16 and is_equal_approx(secs[0][0], -PI / 2) and is_equal_approx(secs[-1][0], PI / 2), "a quarter turn is 15 short straight lengths")
	var c := Vector2(0, 2)     # (length PI over 90 degrees: radius 2)
	check(secs.all(func(s): return absf((s[1] as Vector2).distance_to(c) - 2.0) < 0.001), "...all on one circle of the set radius")
	check((secs[-1][1] as Vector2).x > 0.0 and (secs[-1][1] as Vector2).y > 0.5, "...turning toward its own +z")
	check(is_equal_approx(RunBend.most(0.5, 6.0), rad_to_deg(0.5 / 3.1)), "a thick border can't be bent tighter than its own half thickness")
	var f := RunBend.fit(2.0, 0.3, 9999.0, 80.0, -80.0)
	check(f[0] <= 360.0 and f[1] <= 60.0 and f[2] >= -60.0, "too much of a bend or a cut is brought back to what fits %s" % [f])
	for s in [[2.0, 0.3, 200.0, 0.0, 0.0], [0.5, 0.4, 0.0, 60.0, -60.0], [3.0, 0.9, -170.0, 45.0, 0.0], [12.0, 6.0, 90.0, 0.0, 30.0], [0.4, 0.4, 0.0, -45.0, -45.0]]:
		var q := RunBend.sections(s[0], s[1], s[2], s[3], s[4])
		var ok := true
		for i in q.size() - 1:
			for h in [-s[1] * 0.5, s[1] * 0.5]:
				var a: Vector2 = q[i][1] + q[i][2] * h
				var b: Vector2 = q[i + 1][1] + q[i + 1][2] * h
				ok = ok and (b - a).dot(Vector2(cos(q[i][3]), sin(q[i][3]))) > 0.0
		check(ok, "a run %.1f long and %.1f thick, bent %d and cut %d / %d, never folds over itself" % s)
	# a box, bent: nothing lost, nothing torn
	var box := BoxMesh.new()
	box.size = Vector3(PI, 1.0, 0.4)
	var parts := RunBend.warp_parts("border_wall", [[box, null, 0, Transform3D.IDENTITY]], secs)
	var faces: PackedVector3Array = (parts[0][0] as Mesh).get_faces()
	var vol := 0.0
	for i in range(0, faces.size(), 3):
		vol -= faces[i].dot(faces[i + 1].cross(faces[i + 2])) / 6.0
	check(absf(vol - PI * 0.4) < 0.01, "a straight mesh bent round the curve keeps its volume and faces outward (%.3f of %.3f m3)" % [vol, PI * 0.4])
	var edges := {}
	for i in range(0, faces.size(), 3):
		for j in 3:
			var a := (faces[i + j] * 500.0).round()
			var b := (faces[i + (j + 1) % 3] * 500.0).round()
			edges["%s>%s" % [a, b]] = edges.get("%s>%s" % [a, b], 0) + 1
	var torn := 0
	for k: String in edges:
		var kk := k.split(">")
		torn += 0 if edges.get("%s>%s" % [kk[1], kk[0]], 0) == edges[k] else 1
	check(torn == 0, "...with no crack anywhere along it (%d open edges)" % torn)
	check(faces.size() / 3 <= 12 * 15 * 3, "...and few triangles more (%d for a box of 12)" % (faces.size() / 3))


# ---- what a map keeps ----

func _maps() -> void:
	var plain := ground("hedge_tall", Vector3(6, 2.4, 0.9))
	var p := MapData.clean_piece(plain)
	check(not p.has("bend") and not p.has("cut"), "an edging from an old map has neither key and loads as it was")
	var bent := MapData.clean_piece(ground("hedge_tall", Vector3(6, 2.4, 0.9), {"bend": 90, "cut": [0, -45]}))
	check(bent["bend"] == 90.0 and bent["cut"] == [0.0, -45.0], "a bend and a cut end are kept (%s, %s)" % [bent["bend"], bent["cut"]])
	check(MapData.clean_piece(JSON.parse_string(JSON.stringify(bent))) == bent, "...and come back from a file the same")
	for k in ["grass", "sidewalk", "foam_falls", "cloud_white"]:
		var g := MapData.clean_piece(ground(k, Vector3(4, 1, 1), {"bend": 90, "cut": [30, 30]}))
		check(not g.has("bend") and not g.has("cut"), "%s doesn't bend: the keys are dropped" % k)
	for bad in [{"bend": "x", "cut": 5}, {"bend": NAN, "cut": ["a", INF]}, {"bend": 0, "cut": [0, 0]}, {"cut": [1]}, {"bend": [90]}]:
		var b := MapData.clean_piece(ground("edge_hedge", Vector3(2, 0.4, 0.3), bad))
		check(not b.is_empty() and not b.has("bend") and not b.has("cut"), "nonsense from a map or a builder is dropped %s" % [bad])
	var wild := MapData.clean_piece(ground("border_houses", Vector3(2, 7, 6), {"bend": 1e9, "cut": [1e9, -1e9]}))
	check(absf(wild["bend"]) <= 40.0 and absf(wild["cut"][0]) <= 60.0, "...and too much is brought back to what fits (%s, %s)" % [wild["bend"], wild["cut"]])
	check(MapData.clean_piece(wild) == wild, "...once and for all")


# ---- every kind, bent and cut ----

# Corners drawn in all of a piece's meshes.
func drawn_as(n: Node3D) -> int:
	var sum := 0
	for g in n.find_children("*", "MeshInstance3D", true, false):
		sum += (g as MeshInstance3D).mesh.get_faces().size()
	return sum


func _built() -> void:
	var MapCache = load("res://scripts/map_cache.gd")
	var none := []
	for kind: String in GroundBlock.EDGINGS:
		if not GroundBlock.takes_bend(kind):
			continue
		var s: Vector3 = GroundBlock.DEFAULT_SIZES.get(kind, Vector3(2, 0.2, 0.2))
		var r := s.z * 1.5 + 0.5
		var tidy := {}
		var turns := [{"bend": 90.0}, {"cut": [0.0, -45.0]}]
		if GroundBlock.takes_rough(kind):
			turns += [{"bend": 90.0, "rough": true}, {"cut": [0.0, -45.0], "rough": true}]
		for more: Dictionary in turns:
			var size := Vector3(r * PI / 2.0 if more.has("bend") else s.x, s.y, s.z)
			var p := MapData.clean_piece(ground(kind, size, more))
			var n := GroundBlock.from_piece(p)
			var body: StaticBody3D = n.get_node("Body")
			var shapes := body.get_children().size()
			var want := 15 if more.has("bend") else 2
			if kind == GroundBlock.PrivacyFence.KIND:   # (and a box for every post)
				want += maxi(2, roundi(size.x / 2.4) + 1)
			var drawn := n.find_children("*", "GeometryInstance3D", true, false).size()
			var ok := drawn > 0 and (absi(shapes - want) <= 1 or n.has_node("Guard"))   # (a row of houses: one a house's part, test_edges.gd)
			if more.has("rough"):   # (a run-down row turns corners as well, and is not the tidy one)
				ok = ok and p.get("rough") == true and (p.has("bend") or p.has("cut")) and drawn_as(n) != tidy[more.keys()[0]]
			elif GroundBlock.takes_rough(kind):
				tidy[more.keys()[0]] = drawn_as(n)
			if "hedge" in kind:   # (solid as any wall: Ted, Dec 23)
				ok = ok and body.collision_layer == 1 and not n.has_node("Brush")
			if not ok:
				none.append("%s %s (%d shapes, %d drawn)" % [kind, more, shapes, drawn])
			n.free()
	check(none.is_empty(), "every edging and border kind can be curved and mitered, solid in short lengths, the hedges too %s" % [none])
	var tiny := GroundBlock.from_piece(MapData.clean_piece(ground("border_houses", Vector3(2.0, 7.5, 6.0), {"bend": 15.0})))
	check(tiny.get_node("Body").get_child_count() >= 3, "a length of curve shorter than it is thick still runs along itself")
	tiny.free()
	check(GroundBlock.border_keep_clear(ground("border_wall", Vector3(6, 3, 0.7), {"rot": [0, 0, 0], "bend": 90.0})).size() >= 4, "random props keep off a curved border")


# ---- solid ----

func _solid() -> void:
	var space: PhysicsDirectSpaceState3D = main.get_viewport().get_world_3d().direct_space_state
	var holder := Node3D.new()
	holder.position = Vector3(0, 300, 0)
	main.add_child(holder)
	var base := MapData.clean_piece(ground("border_wall", Vector3(6, 3, 0.7), {"cut": [0, -45]}))
	var run := EditorRun.new()
	var next: Dictionary = EditorRun._onward(base, 1, 6.0, 0.0, 90.0)
	next["cut"] = [45.0, 0.0]
	var curve: Dictionary = EditorRun._onward(next, 1, 2.0 * PI / 2.0, -90.0, 0.0)
	var after: Dictionary = EditorRun._onward(curve, 1, 5.0, 0.0, 0.0)
	var all := [base, MapData.clean_piece(next), MapData.clean_piece(curve), MapData.clean_piece(after)]
	for p in all:
		var n := GroundBlock.from_piece(p)
		n.transform = xf(p)
		holder.add_child(n)
	check(gap(all[0], all[1]) < 0.01 and gap(all[1], all[2]) < 0.01 and gap(all[2], all[3]) < 0.01, "a mitre, a curve and a straight run on: every joint is one seam (%.4f, %.4f, %.4f m)" % [gap(all[0], all[1]), gap(all[1], all[2]), gap(all[2], all[3])])
	await frames(3)
	# thin rays straight at and all round each joint
	var through := 0
	var rays := 0
	for p in all:
		for side in [-1, 1]:
			var e := EditorRun._end(p, side)
			if (p == base and side < 0) or (p == all[3] and side > 0):
				continue
			for k in 72:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 72.0)
				if absf(d.dot(e[1])) > 0.6:
					continue
				var at: Vector3 = holder.position + e[0] + Vector3(0, 1.5, 0) + e[1] * randf_range(-0.004, 0.004)
				rays += 1
				through += 1 if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + d * 2.0, at - d * 2.0)).is_empty() else 0
	check(through == 0 and rays > 150, "nothing gets through a joint (%d of %d rays)" % [through, rays])
	# somebody running along it with a shoulder to the wall, on both sides
	for face in [-1.0, 1.0]:
		var walker := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = CapsuleShape3D.new()
		cs.shape.radius = 0.35
		cs.shape.height = 1.7
		walker.add_child(cs)
		walker.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		main.add_child(walker)
		var path := []       # the way along that face, a little off it
		for p in all:
			for s in RunBend.of(p):
				var q: Vector2 = s[1] + s[2] * face * (0.35 + 0.38)
				path.append(holder.position + xf(p) * Vector3(q.x, 1.2, q.y))
		walker.position = path[0]
		var i := 1
		var ticks := 0
		while i < path.size() and ticks < 900:
			var to: Vector3 = path[i] - walker.position
			if to.length() < 0.15:
				i += 1
				continue
			var e2: Vector3 = to.normalized()
			walker.velocity = (e2 + e2.cross(Vector3.UP) * -face * 0.35).normalized() * 6.0 if to.length() > 0.5 else e2 * 6.0   # (leaning into it)
			walker.move_and_slide()
			ticks += 1
			await physics_frame
		check(i == path.size(), "running along the %s of the whole run never catches (%d of %d points, %d ticks)" % ["front" if face > 0 else "back", i, path.size(), ticks])
		walker.free()
	holder.free()
	# a curved hedge is solid all the way round the bend
	var hp := MapData.clean_piece(ground("hedge_tall", Vector3(2.0 * PI / 2.0, 2.4, 0.9), {"bend": 90.0}))
	var hedge := GroundBlock.from_piece(hp)
	hedge.position = Vector3(0, 400, 0)
	main.add_child(hedge)
	await frames(3)
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.7
	var solid := func(at: Vector3) -> bool:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform.origin = at
		return not space.intersect_shape(q, 1).is_empty()
	var full := RunBend.of(hp).map(func(s): return solid.call(Vector3(s[1].x, 401.0, s[1].y)))
	check(not full.has(false) and not solid.call(Vector3(0, 401, 2)), "a curved hedge is solid all along it and not in the crook of it (%d of %d spots)" % [full.count(true), full.size()])
	hedge.free()


# ---- pulling one in Creative ----

func aim(x: float, z: float) -> void:
	ed.drag_update(Vector3(x, 60, z), Vector3.DOWN, Vector2.ZERO)


func press(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = true
	ed._key(ev)


func wheel(up: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	ed._unhandled_input(ev)


func run_pieces() -> Array:
	return ed.map["pieces"].slice(mark)


var mark := 0


func start(kind: String, at: Vector3, size := []) -> int:
	mark = ed.map["pieces"].size()
	var i: int = ed.place("ground:" + kind, at)
	if not size.is_empty():
		ed.map["pieces"][i]["size"] = size
		ed._refresh_piece(i)
	ed.select(i)
	return i


func _editor() -> void:
	main.open_editor()
	await frames(5)
	ed = main.editor
	# Ted's own: a straight line, then a curve, then straight on again, in one pull
	ed.set_corners(EditorRun.STRAIGHT)
	var i := start("edge_hedge", Vector3(0, 0, 0))
	check(ed._corner_row.visible and not ed._radius_row.visible, "the panel shows the corner styles for an edging")
	ed.pull_tab(2, 1)
	aim(4, 0)
	check(run_pieces().size() == 1 and run_pieces()[0]["size"][0] == 5.0, "pulled straight out it just gets longer (%s)" % [run_pieces()[0]["size"]])
	press(KEY_C)
	check(ed.run.style == EditorRun.MITER, "C: mitered")
	press(KEY_C)
	check(ed.run.style == EditorRun.CURVE and run_pieces().size() == 1, "C again: curved, with nothing curved yet")
	check(ed.shortcuts().any(func(s): return s[0] == "C" and "Curved" in s[1]) and ed.shortcuts().any(func(s): return s[0] == "Wheel" and "radius" in s[1]), "the hint bar says so, and what the wheel does")
	var r0: float = ed.run.radius_for(run_pieces()[0])
	wheel(true)
	wheel(true)
	check(is_equal_approx(ed.run.radius_for(run_pieces()[0]), r0 + 0.5), "the wheel sets the radius (%.2f, was %.2f)" % [ed.run.radius_for(run_pieces()[0]), r0])
	ed.run.set_radius(run_pieces()[0], 2.0)
	aim(4 + 2.0, 2.0)         # (a quarter of the way round a circle of 2 m)
	var ps := run_pieces()
	check(ps.size() == 2 and ps[1]["bend"] == 90.0 and is_equal_approx(ps[1]["size"][0], 3.142), "dragged round, it curves: 90 degrees at 2 m (%s)" % [ps[1]])
	aim(4, 4.0)
	check(run_pieces()[1]["bend"] == 180.0, "...on round to a half circle")
	aim(4 - 2.0, 2.0)
	check(run_pieces()[1]["bend"] == 270.0, "...and three quarters")
	aim(6.0, 2.0)
	press(KEY_C)
	check(ed.run.style == EditorRun.STRAIGHT and run_pieces().size() == 2, "C: straight again, the curve kept")
	aim(6.0, 7.0)
	ps = run_pieces()
	check(ps.size() == 3 and is_equal_approx(ps[2]["size"][0], 5.0) and not ps[2].has("bend"), "...and a straight run goes on from the end of the curve (%s)" % [ps[-1]["size"]])
	check(gap(ps[0], ps[1]) < 0.01 and gap(ps[1], ps[2]) < 0.01, "one continuous hedge, nothing to push together (%.4f, %.4f m)" % [gap(ps[0], ps[1]), gap(ps[1], ps[2])])
	press(KEY_C)
	aim(9.0, 7.0)
	ps = run_pieces()
	check(ps.size() == 4 and ps[2].has("cut") and ps[3].has("cut") and gap(ps[2], ps[3]) < 0.01, "...and a mitered corner on the end of that, cut to one seam (%d pieces, %.4f m)" % [ps.size(), gap(ps[-2], ps[-1])])
	ed._end_drag(true)
	check(ed.selected == ed.map["pieces"].size() - 1 and not ed.run.on, "let go: the last piece is selected, to carry on from")
	check(ed._tabs().size() == 2, "a piece with a cut end has a tab at each end")
	ed.undo()
	check(run_pieces().size() == 1 and run_pieces()[0]["size"][0] == 2.0, "one undo takes the whole pull back (%d pieces)" % run_pieces().size())
	ed.redo()
	check(run_pieces().size() == 4, "...and redo puts it back")
	var saved: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify(ed.map)))
	check(saved["pieces"].slice(mark) == run_pieces(), "saved and opened it is the same")
	# Build together: the others get the same pieces, and a host accepts them
	ed._synced = ed._shared_view(MapData.clean({"pieces": []}))
	var puts: Array = ed._diff_ops().filter(func(o): return o["o"] == "put" and (o["p"].has("bend") or o["p"].has("cut")))
	check(puts.size() == 3 and puts.all(func(o): return MapData.clean_piece(o["p"]) == o["p"]), "sent to the other builders as they are (%d)" % puts.size())
	# copy, group, lock
	ed.select(mark)
	ed.members = [mark + 1, mark + 2, mark + 3]
	ed.group_selected()
	check(run_pieces().all(func(q): return q.has("group") and q["group"] == run_pieces()[0]["group"]), "the pieces group like any others")
	var n0: int = ed.map["pieces"].size()
	ed.copy_selected()
	ed._put_copy(Vector3(30, 0, 30), false)
	var copies: Array = ed.map["pieces"].slice(n0)
	check(copies.size() == 4 and copies.any(func(q): return q.get("bend", 0) == 90.0) and gap(copies[0], copies[1]) < 0.02, "a copy keeps its curve and its seams (%d pieces)" % copies.size())
	ed.select(mark)
	ed.toggle_locked()
	ed.pull_tab(2, -1)
	check(ed.drag == "" and not ed.run.on, "a locked one can't be pulled")
	ed.toggle_locked()
	# cancelled: as if nothing happened
	ed.set_corners(EditorRun.CURVE)
	i = start("edge_fence", Vector3(-20, 0, 0))
	var was: Dictionary = ed.map["pieces"][i].duplicate(true)
	ed.pull_tab(2, -1)
	aim(-23.0, 1.5)
	check(run_pieces().size() == 2 and run_pieces()[1].has("bend") and gap(run_pieces()[0], run_pieces()[1]) < 0.01, "begun as a curve, the other end: the piece stays and a curve goes on from it")
	ed._end_drag(false)
	check(run_pieces().size() == 1 and run_pieces()[0] == was, "Esc: gone again")
	# a curve can be pulled further round, or carried on
	ed.select(i)
	ed.pull_tab(2, 1)
	ed.run.set_radius(was, 1.5)
	aim(-19.0 + 1.5, 1.5)
	ed._end_drag(true)
	check(run_pieces()[1]["bend"] == 90.0, "a quarter curve")
	var fixed: Vector3 = EditorRun._end(run_pieces()[1], -1)[0]
	ed.pull_tab(2, 1)
	aim(-19.0, 3.0)
	check(run_pieces().size() == 2 and run_pieces()[1]["bend"] == 180.0 and EditorRun._end(run_pieces()[1], -1)[0].distance_to(fixed) < 0.01, "pulling a curve's tab bends it further round from the same start (%s)" % [run_pieces()[1]["bend"]])
	press(KEY_SPACE)
	aim(-20.5, 4.5)
	check(run_pieces().size() == 3 and signf(run_pieces()[2]["bend"]) == -1.0 and gap(run_pieces()[1], run_pieces()[2]) < 0.01, "Space keeps it and starts another: an S (%s)" % [run_pieces()[-1].get("bend")])
	ed._end_drag(true)
	# changing style and back leaves no trace
	ed.set_corners(EditorRun.STRAIGHT)
	i = start("border_wall", Vector3(0, 0, -30))
	ed.pull_tab(2, 1)
	aim(8, -26)
	var square := run_pieces().duplicate(true)
	check(square.size() == 2 and not square.any(func(q): return RunBend.bends(q)), "straight: two plain pieces, as always")
	press(KEY_C)
	aim(8, -26)
	var cut := run_pieces()
	check(cut.size() == 2 and cut[0]["cut"][1] == -45.0 and cut[1]["cut"][0] == 45.0 and gap(cut[0], cut[1]) < 0.01, "C: the same corner mitered at once (%s, %s)" % [cut[0]["cut"], cut[1]["cut"]])
	press(KEY_C)
	check(run_pieces()[0].get("cut") == null, "C: the corner makes way for the curve")
	press(KEY_C)
	aim(8, -26)
	var three := run_pieces().size()
	press(KEY_BACKSPACE)
	check(three > 2 and ed.run.style == EditorRun.CURVE and run_pieces().size() == 2 and run_pieces()[1].has("bend"), "Backspace takes the last bit back: the curve again (%d pieces, was %d)" % [run_pieces().size(), three])
	press(KEY_BACKSPACE)
	check(ed.run.style == EditorRun.MITER and run_pieces() == cut, "...and again: the mitered corner, exactly as it was")
	press(KEY_BACKSPACE)
	check(run_pieces() == cut, "...with nothing more to take back")
	ed._end_drag(false)
	check(run_pieces().size() == 1, "...and Esc clears it")
	# every heading, both ends, runs along z too, thick kinds: always one seam
	var worst := 0.0
	var bad := []
	for kind: String in ["edge_hedge", "border_wall", "border_houses"]:
		var big: float = {"edge_hedge": 6.0, "border_wall": 9.0, "border_houses": 30.0}[kind]
		for along_z in [false, true]:
			for side: int in [1, -1]:
				for deg: int in range(20, 341, 20):
					if absi(deg - 180) < 50:
						continue
					for st in [EditorRun.MITER, EditorRun.CURVE]:
						var s: Vector3 = GroundBlock.DEFAULT_SIZES[kind]
						ed.set_corners(st)
						i = start(kind, Vector3(0, 0, 0), [s.z, s.y, s.x] if along_z else [])
						ed.pull_tab(3 if along_z else 2, side)
						var way: Vector3 = (Vector3.BACK if along_z else Vector3.RIGHT) * side
						aim(way.x * big, way.z * big)
						var from: Vector3 = way * (big if st == EditorRun.MITER else s.x * 0.5)
						var to: Vector3 = from + way.rotated(Vector3.UP, deg_to_rad(deg)) * big
						aim(to.x, to.z)
						var got := run_pieces().duplicate(true)
						ed._end_drag(false)
						if got.size() < 2:
							bad.append([kind, along_z, side, deg, st, got.size()])
							continue
						var g0: Dictionary = got[0]
						if not RunBend.bends(g0) and along_z:
							g0 = EditorRun.along_x(g0, 3, side)[0]
						if gap(g0, got[1]) > 0.02:
							bad.append([kind, along_z, side, deg, st, gap(g0, got[1])])
						worst = maxf(worst, gap(g0, got[1]))
						ed.map["pieces"].resize(mark)
						ed._rebuild_all()
						ed.select(-1)
	check(bad.is_empty(), "every heading from either end: one seam (worst %.4f m) %s" % [worst, bad.slice(0, 6)])
	# foam keeps its own pull
	ed.set_corners(EditorRun.CURVE)
	i = start("foam_suds", Vector3(20, 0, -20))
	ed.pull_tab(2, 1)
	check(not ed.run.on, "foam and clouds are pulled as before")
	ed._end_drag(false)
	ed.set_corners(EditorRun.STRAIGHT)


# ---- one pull, one group (Ted, Dec 21) ----

func gids() -> Array:
	return run_pieces().map(func(q): return q.get("group", ""))


func one_group(n: int) -> bool:
	var g := gids()
	return g.size() == n and g[0] != "" and g.all(func(x): return x == g[0])


# Everything from `mark` on is selected, and the piece in hand has its end tabs.
func all_in_hand() -> bool:
	var got: Array = [ed.selected] + ed.members
	got.sort()
	return got == range(mark, ed.map["pieces"].size()) and ed._tabs().size() >= 2


func _grouping() -> void:
	ed.set_corners(EditorRun.STRAIGHT)
	var i := start("edge_hedge", Vector3(0, 0, 40))
	ed.pull_tab(2, 1)
	aim(4, 40)
	ed._end_drag(true)
	check(run_pieces().size() == 1 and gids() == [""] and ed.members.is_empty(), "a plain longer straight has no group")
	var plain := run_pieces().duplicate(true)
	ed.pull_tab(2, 1)
	aim(6, 45)
	press(KEY_SPACE)
	aim(12, 45)
	check(gids().all(func(g): return g == ""), "(nothing is grouped while it is still being pulled)")
	ed._end_drag(true)
	var n := run_pieces().size()
	check(n >= 3 and one_group(n), "let go after a corner or more: all %d pieces are one group" % n)
	check(all_in_hand() and ed.selected == ed.map["pieces"].size() - 1, "...selected as one, the new end in hand with its tabs")
	var g0: String = gids()[0]
	# saved, opened
	var file := "user://test_corners_group.json"
	check(MapData.save_file(ed.map, file) and MapData.load_file(file)["pieces"].slice(mark).map(func(q): return q.get("group", "")) == gids(), "the group is there after saving and opening the map")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	# undo
	ed.undo()
	check(run_pieces() == plain, "ONE undo takes back the pieces and the group")
	ed.redo()
	check(one_group(n) and gids()[0] == g0, "...and redo brings back both")
	# they move as one
	ed.select(mark)
	check(all_in_hand(), "a click on any of them selects them all")
	var from := run_pieces().map(func(q): return MapData.vec(q["pos"]))
	ed.nudge(KEY_PAGEUP, false)
	var by := run_pieces().map(func(q): return MapData.vec(q["pos"]))
	check(range(n).all(func(k): return (by[k] - from[k]).is_equal_approx(by[0] - from[0])) and by[0] != from[0], "...and they move as one")
	ed.undo()
	# carrying on, with the whole group selected
	ed.select(ed.map["pieces"].size() - 1)
	var stay := run_pieces().duplicate(true)
	ed.set_corners(EditorRun.CURVE)
	var tab: Array = ed._tabs().filter(func(t): return ed._slab_end(ed.piece(ed.selected), t[0]))[0]
	var out: Vector3 = ed._tab_out(ed.piece(ed.selected), tab[0], tab[1])
	var side := out.cross(Vector3.UP)
	var to: Vector3 = tab[2] + out * 3.0 + side * 3.0
	ed.pull_tab(tab[0], tab[1])
	check(ed.run.on, "its tab can be pulled on with the group selected")
	aim(to.x, to.z)
	check(run_pieces().size() > n, "...round a curve")
	ed._end_drag(false)
	check(run_pieces() == stay and all_in_hand(), "Esc: the group is as it was, and still selected")
	ed.pull_tab(tab[0], tab[1])
	aim(to.x, to.z)
	ed._end_drag(true)
	check(run_pieces().size() > n and one_group(run_pieces().size()) and gids()[0] == g0 and all_in_hand(), "carried on from its end: the new pieces join the same group (%d, were %d)" % [run_pieces().size(), n])
	check(run_pieces().slice(0, n - 1) == stay.slice(0, n - 1), "...and the others in it are left alone")
	ed.undo()
	check(run_pieces() == stay, "...one undo takes only those back")
	# ungroup
	ed.select(mark)
	ed.ungroup_selected()
	ed.select(mark)
	check(gids().all(func(g): return g == "") and ed.members.is_empty(), "Ungroup splits it")
	# into a group there was before, with a locked piece in it
	ed.set_corners(EditorRun.STRAIGHT)
	i = start("edge_fence", Vector3(-30, 0, 40))
	var other: int = ed.place("block", Vector3(-30, 0, 50))
	ed.select(i)
	ed.toggle_member(other)
	ed.group_selected()
	g0 = gids()[0]
	ed.pull_tab(2, 1)
	aim(-26, 44)
	ed._end_drag(true)
	check(run_pieces().size() == 3 and one_group(3) and gids()[0] == g0 and all_in_hand(), "a piece that has a group: the new ones join it")
	ed.undo()
	ed.map["pieces"][other]["locked"] = true
	ed.select(i)
	ed.pull_tab(2, 1)
	check(ed.drag == "", "with a locked piece in the group selected, nothing is pulled")
	ed.members.clear()     # (Alt + click: just the one)
	ed.pull_tab(2, 1)
	aim(-26, 44)
	ed._end_drag(true)
	check(one_group(3) and ed.members.is_empty() and ed.selected == mark + 2, "Alt + clicked, it can be; then only the new end is selected")
	ed.pull_tab(3, 1)
	check(ed.run.on, "...so that one can be pulled on")
	ed._end_drag(false)
	# Build together
	i = start("border_wall", Vector3(40, 0, 40))
	var net = load("res://scripts/net_game.gd").new()     # (a host with nobody there yet)
	net.main = main
	net.is_host = true
	main.net = net
	ed.online = true
	ed.can_edit = true
	ed._synced = ed._shared_view(ed.map)
	var before: Dictionary = ed.map.duplicate(true)
	ed.pull_tab(2, 1)
	aim(50, 50)
	ed._end_drag(false)
	check(ed.map["pieces"] == before["pieces"] and ed._diff_ops().is_empty(), "building together, Esc: nothing left and nothing to send")
	ed.pull_tab(2, 1)
	aim(50, 50)
	ed._end_drag(true)
	check(one_group(2) and ed._diff_ops().is_empty(), "building together: grouped as well, and sent")
	var mine: Array = run_pieces().duplicate(true)
	ed._synced = ed._shared_view(before)
	var ops: Array = JSON.parse_string(JSON.stringify(ed._diff_ops()))
	check(ops.size() == 2, "...as two edits, one a piece (%d)" % ops.size())
	ed.map = before.duplicate(true)      # (the host's map, before they come)
	ed._rebuild_all()
	net.build_claims = {7: str(mine[1]["id"])}     # (as if from another builder, with the new end in hand)
	var took: Array = ops.map(func(o): return net._build_check(7, o))
	check(took.all(func(o): return not o.is_empty()), "a host accepts them")
	ed.apply_remote(took)
	check(run_pieces() == mine and one_group(2), "...and has the same pieces in the same group")
	net.build_claims.clear()
	# someone else has a piece of the group in hand
	ed.claims[7] = ed.piece_id(mark)
	ed.select(mark + 1)
	ed.pull_tab(3, 1)
	aim(40, 60)
	ed._end_drag(true)
	check(run_pieces().size() == 3 and one_group(3) and run_pieces()[0] == mine[0] and not ed.members.has(mark), "carried on while someone else has another piece of it: joined, and theirs is left alone")
	ed.undo()
	check(run_pieces() == mine, "...and undone")
	ed.claims.erase(7)
	ed.online = false
	main.net = null
	net.free()
	ed.select(-1)


# ---- curbs (Dec 22) ----

func _curbs() -> void:
	# a straight curb piece has the corner buttons, and becomes the stretchable curb, just where it is, when one is picked
	mark = ed.map["pieces"].size()
	var i: int = ed.place("building:curb", Vector3(60, 0, 60))
	ed.map["pieces"][i] = ed._cleaned_piece((ed.map["pieces"][i] as Dictionary).merged({"size": [3.0, 1.0, 1.0], "color": "#ffcc22", "look": 3, "rot": [0.0, 30.0, 0.0]}, true))
	ed._refresh_piece(i)
	ed.select(i)
	var was: Dictionary = ed.map["pieces"][i].duplicate(true)
	var box: AABB = ed._local_box(ed.nodes[i])
	check(ed._corner_row.visible and not ed._corner_btns.any(func(b: Button) -> bool: return b.button_pressed), "a straight curb piece shows the corner styles, none of them picked")
	press(KEY_C)
	var now: Dictionary = ed.map["pieces"][i]
	var is_now: AABB = ed._local_box(ed.nodes[i])
	check(GroundBlock.kind_of(now) == "edge_curb" and now["pos"] == was["pos"] and now["rot"] == was["rot"] and now["color"] == "#ffcc22" and now["wear"] == 3,
			"picking one makes it the stretchable curb, in its place, color and condition (%s)" % [now])
	check(is_now.position.is_equal_approx(box.position) and is_now.size.is_equal_approx(box.size), "...and its size (%s, was %s)" % [is_now, box])
	check(ed._corner_btns.any(func(b: Button) -> bool: return b.button_pressed) and ed.shortcuts().any(func(s): return s[0] == "C"), "...with the style shown")
	ed.undo()
	check(ed.map["pieces"][i] == was, "one undo gives the old piece back (%s, was %s)" % [ed.map["pieces"][i], was])
	# round a corner in each style, to either side: one seam, the road side the same all the way
	var off := []
	var bent := 0
	for style in 3:
		for end in [1, -1]:
			for to in [4.0, -4.0]:
				ed.set_corners(style)
				start("edge_curb", Vector3(-60, 0, 60))
				ed.pull_tab(2, end)
				if style == EditorRun.CURVE:
					ed.run.set_radius(run_pieces()[0], 2.0)
				aim(-60 + end * 4.0, 60)
				aim(-60 + end * (3.0 if style == EditorRun.CURVE else 4.0), 60 + to)
				var ps := run_pieces()
				ed._end_drag(true)
				bent += int(ps.any(func(q): return RunBend.bends(q)))
				if ps.size() != 2 or gap(ps[0], ps[1]) > 0.01 or not flush(ps[0], ps[1]):
					off.append([EditorRun.NAMES[style], end, to, ps.map(func(q): return [q["size"][0], q["rot"], q.get("cut"), q.get("bend")])])
				ed.undo()
	check(off.is_empty() and bent == 12, "a curb turns a corner straight, mitered and curved, both ways round, and its two pieces meet flush %s" % [off])
	ed.set_corners(EditorRun.STRAIGHT)


# Do the drawn ends of two joined pieces meet corner for corner, slope and all?
func flush(p: Dictionary, q: Dictionary) -> bool:
	var ends := []
	for e: Dictionary in [p, q]:
		var n: Node3D = GroundBlock.from_piece(e)
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var pts := []
		for side in 2:
			var s: Array = RunBend.of(e)[0 if side == 0 else -1]
			var at := []
			for v: Vector3 in mi.mesh.get_faces():
				var on: Vector2 = Vector2(v.x, v.z) - s[1]
				if absf(on.cross((s[2] as Vector2).normalized())) < 0.002 and on.length() < 1.0:
					at.append(xf(e) * v)
			pts.append(at)
		ends.append(pts)
		n.free()
	return ends[0].any(func(a: Array) -> bool: return ends[1].any(func(b: Array) -> bool:
		return a.size() > 4 and b.size() > 4 and a.all(func(v: Vector3) -> bool: return b.any(func(w: Vector3) -> bool: return v.distance_to(w) < 0.004))))
