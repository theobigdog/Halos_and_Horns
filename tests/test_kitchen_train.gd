# The little train on the shelf round the kitchen of Well Done (well_done_train.gd, Dec 28). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_kitchen_train.gd
# It goes all the way round, by the clock alone and the same in every game; no car ever leaves the shelf, touches the wall, the brass rail or
# the next car; nothing can be put or stand on the shelf in its way; and the covers and dishes that were up there are gone.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Rides = preload("res://scripts/rides.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Rail = preload("res://scripts/well_done_train.gd")
const Shapes = preload("res://scripts/well_done_shapes.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _train_of(n: Node3D) -> Node3D:
	return n.find_children("*", "Node3D", true, false).filter(func(c): return c.has_method("go"))[0]


func _run() -> void:
	var piece := {}
	for p: Dictionary in MapData.load_file("res://maps/well_done.json")["pieces"]:
		if p.get("kind", "") == "wd_train":
			piece = p
	check(not piece.is_empty() and piece.get("locked", false), "Well Done has its train, locked like the rest of the map")
	var one := _made(piece)
	var two := _made(piece)
	await process_frame
	_same(one, two)
	_on_the_shelf(one, piece)
	_rattles(one, two)
	await _whistles(one, two, piece)
	_bill(one)
	await _empty_shelf(piece)
	check(not PropLib.TYPES.keys().any(func(t): return "wd_train" in str(t)), "nobody can be it")
	Rides.preview_time = -1.0
	one.queue_free()   # (they still rattle: quiet before the game goes)
	two.queue_free()
	await create_timer(0.3).timeout
	print("test_kitchen_train: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _made(p: Dictionary) -> Node3D:
	var n: Node3D = HB.make("wd_train", int(p.get("look", 0)))
	n.scale = MapData.vec(p["size"])
	n.position = MapData.vec(p["pos"])
	root.add_child(n)
	return n


# All of it follows from the clock.
func _same(one: Node3D, two: Node3D) -> void:
	var a := _train_of(one)
	var b := _train_of(two)
	var lap: float = a.line.long / Rail.SPEED
	var worst := 0.0
	var far := 0.0
	var last: Vector3 = Vector3.INF
	var jump := 0.0
	for i in 400:
		var t := 1766900000.0 + lap * i / 400.0
		a.go(t)
		b.go(1766900000.0 - 7.3 * i)     # (another game, busy with something else before)
		b.go(t + lap * 3.0)
		for c in a.cars.size():
			worst = maxf(worst, (a.cars[c][0] as Node3D).global_position.distance_to((b.cars[c][0] as Node3D).global_position))
		var at: Vector3 = (a.cars[0][0] as Node3D).global_position
		if last != Vector3.INF:
			jump = maxf(jump, at.distance_to(last))
		last = at
		far = maxf(far, maxf(absf(at.x), absf(at.z + 12.0)))
	check(worst < 0.002, "two games with the same clock see every car in the same place, a lap of %.0f s and three laps later too (%.4f m apart at most)" % [lap, worst])
	check(jump < a.line.long / 400.0 + 0.01 and far > 11.6, "...going all the way round without a jump (%.2f m between two looks %.2f s apart)" % [jump, lap / 400.0])
	Rides.preview_time = 1766900123.0
	a._process(0.016)
	b._process(0.016)
	check((a.cars[3][0] as Node3D).global_position.is_equal_approx((b.cars[3][0] as Node3D).global_position), "...and by itself it goes by the clock of the rides")


# Every corner of every car, all the way round, against the wall, the rail and its neighbors.
func _on_the_shelf(one: Node3D, piece: Dictionary) -> void:
	var t := _train_of(one)
	var half: float = Rail.UNIT.x * MapData.vec(piece["size"]).x * 0.5
	var rail := Rail.Line.new(half * 2.0, half * 2.0, Rail.RAIL, Rail.BEND - (Rail.RAIL - Rail.INSET))
	var r := rail.r
	var pts := []        # per car: its points in its own space
	for c: Array in t.cars:
		var mine := PackedVector3Array()
		for mi: MeshInstance3D in (c[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			for v in mi.mesh.get_faces():
				mine.append(mi.position + v)
		pts.append(mine)
	var wall := 9.0
	var edge := 9.0
	var low := 9.0
	var gap := 9.0
	for i in 160:
		t.go(i * t.line.long / Rail.SPEED / 160.0 * 0.26)     # (a quarter of the way round, a corner in it: the rest is the same)
		var boxes := []
		for c in t.cars.size():
			var xf: Transform3D = (t.cars[c][0] as Node3D).transform
			var ahead := -9.0
			var behind := 9.0
			for j in range(0, pts[c].size(), 7):
				var p: Vector3 = xf * pts[c][j]
				wall = minf(wall, half - maxf(absf(p.x), absf(p.z)))
				low = minf(low, p.y)
				# how far outside the rail's line (it is a rectangle with round corners)
				var q := Vector2(absf(p.x), absf(p.z)) - (rail.half - Vector2(r, r))
				var out := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r
				edge = minf(edge, out)
				ahead = maxf(ahead, pts[c][j].x)
				behind = minf(behind, pts[c][j].x)
			boxes.append([xf, ahead, behind])
		for c in boxes.size() - 1:
			var tail: Vector3 = (boxes[c][0] as Transform3D) * Vector3(boxes[c][2], 0.03, 0.0)
			var nose: Vector3 = (boxes[c + 1][0] as Transform3D) * Vector3(boxes[c + 1][1], 0.03, 0.0)
			gap = minf(gap, (tail - nose).dot((boxes[c][0] as Transform3D).basis.x.normalized()))
	check(wall > 0.015, "no car touches the wall (%.3f m to spare)" % wall)
	check(edge > 0.015, "no car touches the brass rail, in the corners neither (%.3f m to spare)" % edge)
	check(low > 0.05, "nor hangs into the track (%.3f m over the shelf)" % low)
	check(gap > -0.012, "nor runs into the next (their hooks meet: %.3f m)" % gap)


func _bill(one: Node3D) -> void:
	var tris := {"track": 0, "cars": 0}
	var most := 0
	var t := _train_of(one)
	for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		var n := mi.mesh.get_faces().size() / 3
		tris["cars" if t.is_ancestor_of(mi) else "track"] += n
	for c: Array in t.cars:
		var n := 0
		for mi: MeshInstance3D in (c[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			n += mi.mesh.get_faces().size() / 3
		most = maxi(most, n)
		print("      %s: %d triangles" % [(c[0] as Node3D).name, n])
	check(tris["track"] + tris["cars"] < 40000, "under the budget for a structure: %d triangles of track, %d of train (a car %d at most)" % [tris["track"], tris["cars"], most])


# Softly, near it only, out of the train itself and everywhere the same.
func _rattles(one: Node3D, two: Node3D) -> void:
	var sfx: GDScript = load("res://scripts/sfx.gd")
	var a := _train_of(one)
	var b := _train_of(two)
	var v: AudioStreamPlayer3D = a.voice
	check(v != null and v.stream == sfx.file("train_rattle") and v.stream.loop and v.playing and sfx.bus_for(v.stream) == sfx.BRIGHT_BUS, "it rattles, round and round, with its highs")
	var p := v.stream.instantiate_playback()
	p.start(0.0)
	var top := 0.0
	for s: Vector2 in p.mix_audio(1.0, int(v.stream.get_length() * AudioServer.get_mix_rate())):
		top = maxf(top, absf(s.x))
	check(top > 0.1 and top < 0.4 and v.volume_db <= -6.0 and v.unit_size <= 3.0, "...softly: the file itself is quiet (its loudest %.2f)" % top)
	check(v.max_distance > 0.0 and v.max_distance <= 10.0, "...and nobody further off than %.0f m hears it" % v.max_distance)
	var off := 0.0
	for i in 40:
		var t := 1766900000.0 + 2.9 * i
		a.go(t)
		b.go(t)
		off = maxf(off, maxf(v.position.distance_to((a.cars[a.cars.size() / 2][0] as Node3D).position), v.position.distance_to(b.voice.position)))
	check(off < 0.001 and one.find_children("*", "AudioStreamPlayer3D", true, false).size() == 2, "...from the middle of the train, wherever it is, in the same place in every game")


# The whistle (Dec 29): out of the engine, about once a lap, by the clock alone. Two games whose frames never fall together begin it at the
# same moment; whoever comes in the middle of it hears the rest of it, and nobody hears one that is over.
func _whistles(one: Node3D, two: Node3D, piece: Dictionary) -> void:
	var sfx: GDScript = load("res://scripts/sfx.gd")
	var a := _train_of(one)
	var b := _train_of(two)
	var v: AudioStreamPlayer3D = a.whistle
	var long := v.stream.get_length()
	check(v.stream == sfx.file("train_whistle") and not v.stream.loop and sfx.bus_for(v.stream) == sfx.BRIGHT_BUS and long > 1.0 and long < 8.0, "it whistles, %.1f s, once and not round and round" % long)
	check(v.max_distance > a.voice.max_distance + 5.0 and v.max_distance <= 30.0 and v.unit_size == a.voice.unit_size, "...heard as far as %.0f m, further than the rattle, not all over the map" % v.max_distance)
	var began := [[], []]
	var base := floorf(1766900000.0 / Rail.WHISTLES) * Rail.WHISTLES + 40.0
	var steps := [0.0167, 0.0411]
	for i in 2:
		var tr: Node3D = [a, b][i]
		tr.whistle.stop()
		tr._blown = false
		var t := base
		while t < base + 330.0:
			var before: bool = tr._blown
			tr.blow(t)
			if tr._blown and not before:
				began[i].append(t - base)
			t += steps[i]
	var apart := 0.0
	for i in mini(began[0].size(), began[1].size()):
		apart = maxf(apart, maxf(absf(began[0][i] - began[1][i]), absf(began[0][i] - (Rail.WHISTLES * (i + 1) - 40.0))))
	check(began[0].size() == 3 and began[1].size() == 3 and apart < 0.05, "...every %.0f s, in two games at the same moment (three times in five and a half minutes, %.3f s apart at most)" % [Rail.WHISTLES, apart])
	var off := 0.0
	for i in 40:
		a.go(base + 2.9 * i)
		b.go(base + 2.9 * i)
		off = maxf(off, maxf(v.position.distance_to((a.cars[0][0] as Node3D).position), v.position.distance_to(b.whistle.position)))
	check(off < 0.001, "...out of the engine, wherever it is")
	# (one who comes in: in the middle of a whistle, and between two)
	var half := long * 0.5
	Rides.preview_time = base - 40.0 + Rail.WHISTLES + half
	var late := _made(piece)
	for i in 4:
		await process_frame
		await physics_frame
	var c := _train_of(late)
	var at: float = c.whistle.get_playback_position()
	check(c.whistle.playing and at > half - 0.05 and at < half + 0.6, "whoever comes in the middle of it hears the rest of it (from %.2f s on)" % at)
	Rides.preview_time = base
	late.queue_free()
	late = _made(piece)
	for i in 4:
		await process_frame
		await physics_frame
	check(not _train_of(late).whistle.playing and _train_of(late).voice.playing, "...and between two there is the rattle alone")
	late.queue_free()


# A shelf with nothing on it, and nothing stays on it: things as small as a cup, laid on it all along and in a corner, slide off.
func _empty_shelf(piece: Dictionary) -> void:
	var w: Node3D = HB.make("wd_wall", 0)
	w.scale = Vector3(1.0, 1.81, 1.0)
	w.position = Vector3(100, 0, 0)
	root.add_child(w)
	var over := 0
	for mi: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		for v in mi.mesh.get_faces():
			var p: Vector3 = w.global_transform.affine_inverse() * (mi.global_transform * v) * w.scale
			if p.z > Shapes.HT + 0.01 and p.y > Shapes.PLATE_RAIL + 0.002 and p.y < Shapes.PLATE_RAIL + 0.6:
				over += 1
	check(over == 0, "the shelf on a kitchen wall is bare: no covers, no dishes, no bells (%d corners of anything over it)" % over)
	await physics_frame
	await physics_frame
	var space := root.get_world_3d().direct_space_state
	var flat := 0
	var hit := 0
	var looks := []
	for i in 9:
		for j in 6:
			looks.append(Vector3(100.0 - 1.4 + 0.35 * i, 5.0, Shapes.HT + 0.02 + 0.05 * j))
	var half: float = Rail.UNIT.x * MapData.vec(piece["size"]).x * 0.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in 4:
				var c := half - Rail.SHELF - 0.02 - 0.045 * i
				looks.append(MapData.vec(piece["pos"]) + Vector3(sx * c, 1.0, sz * c))
	for from: Vector3 in looks:
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6)
		var got := space.intersect_ray(q)
		if not got.is_empty():
			hit += 1
			if (got["normal"] as Vector3).y > cos(deg_to_rad(50.5)):
				flat += 1
	check(hit > 40 and flat == 0, "the solid on it slopes too steeply to stand or lie on, corners too (%d of %d spots flat)" % [flat, hit])
