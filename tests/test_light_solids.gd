# Nothing you bump into takes the physics longer than it has (Dec 26: running round the hydrant or a car, and all over Cloud
# Nine, the game stood still for a moment again and again).
#   godot --headless -s res://tests/test_light_solids.gd            (-- --all: every model, after a change to them: some minutes)
#   - every model that is far too fine to be solid as drawn has its plain shape (assets/model_solids.res), made from the model as it
#     is now: if not, run tools/make_model_solids.gd -- --missing;
#   - the plain shape lies within a few centimeters of the drawn one, from all sides;
#   - no piece is solid by a hull of more than light_solids.gd MOST corners, and those cut up for it are solid just where they were;
#   - and what it is for: a body beside a hydrant, a taxi, a cloud asks its way many times quicker.
extends SceneTree

const Models = preload("res://scripts/models.gd")
const Light = preload("res://scripts/light_solids.gd")
const Tool = preload("res://tools/make_model_solids.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Bodies = preload("res://scripts/bodies.gd")

# (the pieces that had them: tools of the day counted every kind's)
const ROUND := ["cumulus_bank", "cumulus_tower", "cumulus_puff", "cloud_cottage", "cloud_villa", "cloud_tower", "pearly_gates", "tree_of_life", "qliphoth", "glory_cupola",
		"glory_rotunda", "lighthouse", "darkhouse", "resort_hotel", "hot_tub", "forge", "hell_gate", "tavern"]
const LOOK := ["city/firehydrant", "city/car_taxi", "city/car_pickup", "city/car_motorcycle", "city/car_wreck_old", "dungeon/crates_stacked", "city/trash_A", "halloween/arch_gate"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kinds: Dictionary = (load(Models.SOLIDS) as Resource).get_meta("kinds")
	var old := []
	var wrong := []
	var all := "--all" in OS.get_cmdline_user_args()
	var some: Array = kinds.keys() if all else kinds.keys().filter(func(id): return id in LOOK or id.hash() % 8 == 0)
	for id: String in some:
		if int(kinds[id]["n"]) != Models.faces(id).size() / 3:
			old.append(id)
		elif Tool.busiest(Models.solid_faces(id)) > 1300:
			wrong.append("%s %d" % [id, Tool.busiest(Models.solid_faces(id))])
	check(old.is_empty() and kinds.size() > 400, "%d plain shapes, each made from its model as it is now (%d looked at) %s" % [kinds.size(), some.size(), old])
	check(wrong.is_empty(), "...and none with more than 1300 triangles within reach %s" % [wrong])
	var missing := []
	for id: String in (Models.ids() if all else []):
		if not kinds.has(id) and Models.faces(id).size() / 3 > Tool.FINE and Tool.busiest(Models.faces(id)) > Tool.FINE * 3:
			missing.append(id)
	if all:
		check(missing.is_empty(), "no other model is that fine %s" % [missing])
	for id: String in (kinds.keys() if all else LOOK):
		var f := Models.faces(id)
		var real := TriangleMesh.new()
		real.create_from_faces(f)
		var box := AABB(f[0], Vector3.ZERO)
		for p in f:
			box = box.expand(p)
		var off: Array = Tool.compare(real, Models.solid_faces(id), box)
		check(off[2] <= Tool.SHARE + 0.02, "%s: %d triangles, not %d; %.1f%% of looks from all round more than %.0f cm off" % [id, Models.solid_faces(id).size() / 3, f.size() / 3, off[2] * 100.0, Tool.OFF * 100.0])
	for k: String in ROUND:
		var b: Node3D = HB.make(k, 0)
		var most := 0
		for cs: CollisionShape3D in b.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is ConvexPolygonShape3D:
				most = maxi(most, (cs.shape as ConvexPolygonShape3D).points.size())
		check(most <= Light.MOST, "%s: no hull of more than %d corners (%d)" % [k, Light.MOST, most])
		b.free()
	var before := Light._light.size()
	for k: String in ROUND:
		HB.make(k, 0).free()
	check(Light._light.size() == before, "a second one of each has nothing cut up again (%d hulls)" % before)
	await _the_same()
	var t0 := Time.get_ticks_usec()
	for p: PackedVector3Array in Light._light:
		Light.pieces(p)
	var each := (Time.get_ticks_usec() - t0) / 1000.0 / Light._light.size()
	t0 = Time.get_ticks_usec()
	Models._plain = null
	Models.solid_faces("city/firehydrant")
	print("(cutting up a hull takes %.2f ms, once each; loading the plain shapes %.0f ms, once)" % [each, (Time.get_ticks_usec() - t0) / 1000.0])
	await _quick()
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


# The quickest of many answers to "may I go there?", so a busy PC doesn't count.
func _quick() -> void:
	var body := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = Bodies.make_shape("angel")
	cs.position.y = 0.85
	body.add_child(cs)
	root.add_child(body)
	for id: String in ["city/firehydrant", "city/trash_A"]:
		var drawn := ConcavePolygonShape3D.new()
		drawn.set_faces(Models.faces(id))
		drawn.backface_collision = true
		var a := await _ask(body, drawn)
		var b := await _ask(body, Models._shape(id, Vector3.ONE))
		check(b * 4 < a, "beside %s an answer takes %.2f ms, not %.2f" % [id, b / 1000.0, a / 1000.0])
	for p: PackedVector3Array in Light._light:
		if p.size() == 90:
			var whole := ConvexPolygonShape3D.new()
			whole.points = p
			var a := await _ask(body, whole)
			var b := await _ask(body, whole, Light._light[p])
			check(b * 2 < a, "beside a cloud of %d corners, now %d pieces: %.2f ms, not %.2f" % [p.size(), Light._light[p].size(), b / 1000.0, a / 1000.0])
			break


func _ask(body: CharacterBody3D, shape: Shape3D, parts := []) -> float:
	var st := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = shape
	var box := AABB(_corners(shape)[0], Vector3.ZERO)
	for p in _corners(shape):
		box = box.expand(p)
	c.position = Vector3(-box.get_center().x, 0.9 - box.get_center().y, -box.get_center().z) if shape is ConvexPolygonShape3D else Vector3.ZERO
	st.add_child(c)
	for i in parts.size():
		var more: CollisionShape3D = c if i == 0 else c.duplicate()
		more.shape = parts[i]
		if i > 0:
			st.add_child(more)
	root.add_child(st)
	for i in 2:
		await physics_frame
	# (up to it from outside, then along it; from all round, the mean of eight)
	var hit := KinematicCollision3D.new()
	var sum := 0.0
	for k in 8:
		var turn := Basis(Vector3.UP, k * TAU / 8.0 + 0.2)
		var at := Transform3D(Basis(), turn * Vector3(8.0, 0.02, 0.0))
		if body.test_move(at, turn * Vector3(-8.0, 0, 0), hit):
			at.origin += hit.get_travel() + turn * Vector3(-0.004, 0, 0)
		var best := INF
		for i in 40:
			var t0 := Time.get_ticks_usec()
			body.test_move(at, turn * Vector3(-0.05, 0, 0.08), hit, 0.001, true, 4)
			best = minf(best, Time.get_ticks_usec() - t0)
		sum += best
	st.free()
	await physics_frame
	return sum / 8.0


# Solid where the whole hull is, and nowhere else: 300 spots in and round each, asked of both.
func _the_same() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var off := 0
	var spots := 0
	var most := 0
	var n := 0
	for corners: PackedVector3Array in Light._light:
		var s := ConvexPolygonShape3D.new()
		s.points = corners
		var parts: Array = Light._light[corners]
		n += parts.size()
		most = maxi(most, parts.size())
		var box := AABB(s.points[0], Vector3.ZERO)
		for p in s.points:
			box = box.expand(p)
		var both := []
		for shapes: Array in [[s], parts]:
			var st := StaticBody3D.new()
			for one: Shape3D in shapes:
				var c := CollisionShape3D.new()
				c.shape = one
				st.add_child(c)
			root.add_child(st)
			st.global_position = Vector3(500 + both.size() * 200, 0, 0)
			both.append(st)
		await physics_frame
		await physics_frame
		var space := (both[0] as Node3D).get_world_3d().direct_space_state
		var q := PhysicsPointQueryParameters3D.new()
		for i in 300:
			var at := box.position + box.size * Vector3(rng.randf(), rng.randf(), rng.randf())
			var is_in := []
			for st: Node3D in both:
				q.position = st.global_position + at
				is_in.append(not space.intersect_point(q, 1).is_empty())
			spots += 1
			off += int(is_in[0] != is_in[1])
		for st: Node in both:
			st.free()
	print("(%d hulls cut into %d pieces, one into %d)" % [Light._light.size(), n, most])
	check(Light._light.size() > 40 and off < spots * 0.001, "the pieces are solid where the whole hull was, and nowhere else (%d of %d spots differ)" % [off, spots])


func _corners(shape: Shape3D) -> PackedVector3Array:
	return (shape as ConvexPolygonShape3D).points if shape is ConvexPolygonShape3D else (shape as ConcavePolygonShape3D).get_faces()
