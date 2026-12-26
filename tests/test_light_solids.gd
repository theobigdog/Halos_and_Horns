# Nothing you bump into takes the physics longer than it has (Ted, Dec 26: running round the hydrant or a car, and all over Cloud
# Nine, the game stood still for a moment again and again).
#   godot --headless -s res://tests/test_light_solids.gd            (-- --all: every model, after a change to them: some minutes)
#   - every model that is far too fine to be solid as drawn has its plain shape (assets/model_solids.res), made from the model as it
#     is now: if not, run tools/make_model_solids.gd -- --missing;
#   - the plain shape lies within a few centimeters of the drawn one, from all sides;
#   - no piece is solid by a hull of more than light_solids.gd MOST corners, and those that were are hardly smaller for it;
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
	# (how far a round thing of 32 corners is off one of 90: 1 or 2 cm in each meter it is wide)
	var worst := []
	for s: ConvexPolygonShape3D in Light._light:
		var o := Light.off(s.points, Light._light[s].points)
		var box := AABB(s.points[0], Vector3.ZERO)
		for p in s.points:
			box = box.expand(p)
		worst.append([maxf(o.x, o.y) / maxf(box.get_longest_axis_size(), 0.5), o, s.points.size(), box.size])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	for w: Array in worst.slice(0, 4):
		print("   furthest off: %.1f cm short, %.1f cm out, %d corners, %.2v m" % [w[1].x * 100.0, w[1].y * 100.0, w[2], w[3]])
	check(worst.size() > 100 and worst[0][0] < 0.05 and worst.all(func(w): return maxf(w[1].x, w[1].y) < 0.12), "%d lighter hulls, each within %.1f%% of its size and 12 cm" % [worst.size(), worst[0][0] * 100.0])
	var t0 := Time.get_ticks_usec()
	for s: ConvexPolygonShape3D in Light._light:
		Light.fewer(s.points)
	var each := (Time.get_ticks_usec() - t0) / 1000.0 / Light._light.size()
	t0 = Time.get_ticks_usec()
	Models._plain = null
	Models.solid_faces("city/firehydrant")
	print("(making a hull lighter takes %.2f ms, once each; loading the plain shapes %.0f ms, once)" % [each, (Time.get_ticks_usec() - t0) / 1000.0])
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
	for s: ConvexPolygonShape3D in Light._light:
		if s.points.size() == 90:
			var a := await _ask(body, s)
			var b := await _ask(body, Light._light[s])
			check(b * 3 < a, "beside a cloud of %d corners, now %d: %.2f ms, not %.2f" % [s.points.size(), Light._light[s].points.size(), b / 1000.0, a / 1000.0])
			break


func _ask(body: CharacterBody3D, shape: Shape3D) -> float:
	var st := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = shape
	var box := AABB(_corners(shape)[0], Vector3.ZERO)
	for p in _corners(shape):
		box = box.expand(p)
	c.position = Vector3(-box.get_center().x, 0.9 - box.get_center().y, -box.get_center().z) if shape is ConvexPolygonShape3D else Vector3.ZERO
	st.add_child(c)
	root.add_child(st)
	for i in 2:
		await physics_frame
	# (up to it from outside, then along it)
	var at := Transform3D(Basis(), Vector3(8.0, 0.02, 0.0))
	var hit := KinematicCollision3D.new()
	if body.test_move(at, Vector3(-8.0, 0, 0), hit):
		at.origin += hit.get_travel() + Vector3(-0.004, 0, 0)
	var best := INF
	for i in 80:
		var t0 := Time.get_ticks_usec()
		body.test_move(at, Vector3(-0.05, 0, 0.08), hit, 0.001, true, 4)
		best = minf(best, Time.get_ticks_usec() - t0)
	st.free()
	await physics_frame
	return best


func _corners(shape: Shape3D) -> PackedVector3Array:
	return (shape as ConvexPolygonShape3D).points if shape is ConvexPolygonShape3D else (shape as ConcavePolygonShape3D).get_faces()
