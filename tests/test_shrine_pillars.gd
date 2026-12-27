# The shrine's four pillars are solid, as they are drawn (Dec 27; they could be walked through): for people, disguises, real props, shots
# and the camera. Nobody gets stuck by one, the shrine works as before, and on no map we ship does anything stand in one.
#   godot --headless --fixed-fps 60 -s res://tests/test_shrine_pillars.gd [-- --maps]     (--maps: only the maps; --posts: how plain posts do, as numbers)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Shrine = preload("res://scripts/shrine.gd")
const TOP := Shrine.STEP_TOP
const DRAWN := 1 << 19   # a layer of our own for the look, as triangles

var main: Node
var p
var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


var lost := []   # where we had a speed or a place that is no number


func frames(n: int) -> void:
	for i in n:
		await physics_frame
		_sane("")


func _sane(what: String) -> void:
	if p != null and is_instance_valid(p) and lost.size() < 5 and not (p.velocity.is_finite() and p.global_position.is_finite()):
		lost.append([what, p.possessed_type, p.velocity, p.global_position])


func _initialize() -> void:
	seed(27)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(3)
	if not "--maps" in OS.get_cmdline_user_args():
		main.load_map(MapData.clean({"name": "Shrine", "size": 45, "ceiling": 30, "random_props": 0, "pieces": [
				{"type": "demon_spawn", "pos": [0, 0.1, 30]}, {"type": "angel_spawn", "pos": [0, 0.1, -30]}, {"type": "shrine", "pos": [0, 0, 0]}]}))
		main.role = "demon"
		main.start_practice()
		await frames(5)
		main._start_hunting()
		main.time_left = 100000.0
		main.rescue_off = true
		for b in main.demon_targets():
			b.queue_free()
		p = main.player
		await frames(10)
		if "--flat" in OS.get_cmdline_user_args():
			await _on_flat()
			quit()
			return
		if "--posts" in OS.get_cmdline_user_args():
			await _beside_posts()
			quit()
			return
		await _as_drawn()
		await _walked_into()
		await _shoved()
		await _shots()
		await _camera()
		await _on_top()
		await _between()
		await _used()
	check(lost.is_empty(), "nobody's speed or place is ever lost %s" % [lost])
	await _maps()
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func space() -> PhysicsDirectSpaceState3D:
	return main.get_viewport().find_world_3d().direct_space_state


# The pillars' shapes of a shrine: [[which pillar, CollisionShape3D], ...]
static func pillars(shrine: Node3D) -> Array:
	return shrine.find_children("Pillar*", "CollisionShape3D", true, false).map(func(c: Node) -> Array: return [int(c.name.substr(6, 1)), c])


# What has come into a pillar, 2 cm or more: this shape, there?
func in_one(shape: Shape3D, at: Transform3D, deep := 0.02) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var less := shape.duplicate() as Shape3D
	if less is BoxShape3D:
		less.size = (less.size - Vector3.ONE * deep * 2.0).max(Vector3.ONE * 0.01)
	elif less is CylinderShape3D or less is CapsuleShape3D:
		less.radius = maxf(less.radius - deep, 0.005)
		less.height = maxf(less.height - deep * 2.0, 0.01)
	q.shape = less
	q.transform = at
	q.collision_mask = 1
	for hit in space().intersect_shape(q, 32):
		var body: Node = hit["collider"]
		if body is StaticBody3D and main.shrine.is_ancestor_of(body) and (body.shape_owner_get_owner(body.shape_find_owner(hit["shape"])) as Node).name.begins_with("Pillar"):
			return true
	return false


# Where our solid shape is: [shape, Transform3D].
func my_shape() -> Array:
	if p.possessed_type != "":
		var at: Transform3D = p.solid_shape()[1]
		if PropLib.TYPES[p.possessed_type].get("round", false):   # (it rolls, and is as wide whichever way up)
			at.basis = Basis()
		return [p.solid_shape()[0], at]
	return [p.shape_node.shape, p.shape_node.global_transform]


func am_in_one() -> bool:
	return in_one(my_shape()[0], my_shape()[1])


# How far into one, in cm: 0, 2, 4, ... 12 (at the most looked for).
func how_deep(shape: Shape3D, at: Transform3D) -> int:
	var deep := 0
	while deep < 12 and in_one(shape, at, (deep + 2) * 0.01):
		deep += 2
	return deep


# How long we were in one, for all of a walk: call it every step. More than 4 cm counts (a rolling pumpkin's side is that far over a low foot;
# and what is drawn turns and rocks a little past what stops us, at a wall as well).
const DEEP := 4
const SHORT := 20   # steps: a third of a second, a big thing turning as it slips by
var _in_for := 0
var _in_most := 0
var _in_deep := 0
func _look_in() -> void:
	_in_deep = how_deep(my_shape()[0], my_shape()[1])
	_in_for = _in_for + 1 if _in_deep > DEEP else 0
	_in_most = maxi(_in_most, _in_for)


# Instead of the pillars, for as long as `on`: plain round posts as thick as their shafts (how anything takes a thin post in this game).
func _posts(on: bool) -> void:
	for e: Array in pillars(main.shrine):
		if e[1].name.ends_with("post"):
			e[1].free()
		else:
			e[1].disabled = on
	if on:
		var body: Node = pillars(main.shrine)[0][1].get_parent()
		for k in 4:
			var cs := CollisionShape3D.new()
			var c := CylinderShape3D.new()
			c.radius = 0.1
			c.height = 1.32
			cs.shape = c
			cs.name = "Pillar%d_post" % k
			body.add_child(cs)
			cs.global_position = main.shrine.global_position + Shrine.pillar_at(k) + Vector3(0, 0.66, 0)


# Us, there: in our own body (type "") or as a prop.
func stand(who: String, at: Vector3, yaw := 0.0) -> void:
	p.test_input = {}
	if p.possessed_type != "":
		p.unpossess()
	p.set_role(who if who in ["angel", "demon"] else "demon")
	p.global_position = Vector3(20, 0.02, 0)
	p.velocity = Vector3.ZERO
	if not who in ["angel", "demon"]:
		p.force_possess(who)
		p.visual_root.rotation.y = yaw
	p.global_position = at
	p.velocity = Vector3.ZERO


func walk(way: Vector3, more := {}) -> void:
	var dir: Vector3 = p.move_basis().inverse() * way
	p.test_input = {"dir": Vector2(dir.x, dir.z).normalized()}
	p.test_input.merge(more)


func out_from(k: int) -> Vector3:
	return Vector3(Shrine.pillar_at(k).x, 0, Shrine.pillar_at(k).z).normalized()


# ---------------------------------------------------------------- the shape

func _as_drawn() -> void:
	var all := pillars(main.shrine)
	check(all.size() == 2 * 4 + 2 * 12 and range(4).all(func(k: int) -> bool: return all.any(func(e: Array) -> bool: return e[0] == k)), "each of the four pillars has its shapes (%d)" % all.size())
	# the same on every graphics setting: the host's are everybody's
	var G: GDScript = load("res://scripts/graphics.gd")
	var was: int = G.quality
	var made := []
	for q: int in [0, 2]:
		G.quality = q
		var s: Node3D = Shrine.new()
		s.build()
		made.append(pillars(s).map(func(e: Array) -> Array: return [e[1].name, e[1].position, e[1].shape.points]))
		s.free()
	G.quality = was
	check(made[0] == made[1], "...the very same ones on Low and on High")
	# against the look, by rays from all round and from above
	var tris := PackedVector3Array()
	for n: String in ["Stone", "Necks", "Halos"]:
		tris.append_array((main.shrine.get_node(n) as MeshInstance3D).mesh.get_faces())
	var look := StaticBody3D.new()
	look.collision_layer = DRAWN
	var cs := CollisionShape3D.new()
	var con := ConcavePolygonShape3D.new()
	con.backface_collision = true
	con.set_faces(tris)
	cs.shape = con
	look.add_child(cs)
	main.world_root.add_child(look)
	await frames(2)
	var res := {}
	for k in 4:
		var foot := Shrine.pillar_at(k)
		var kind := "holy" if k % 2 == 0 else "demonic"
		for y in range(4, 180, 4):
			for t in 16:
				var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * t / 16.0)
				for side: float in ([0.0] if k % 2 == 0 else [0.0, -0.1, 0.1, -0.2, 0.2, -0.3, 0.3]):
					var mid := foot + Vector3(0, y * 0.01, 0) + way.cross(Vector3.UP) * side
					_ray_both(res, kind, mid + way * 0.7, mid - way * 0.3)
		for x in range(-9, 10):
			for z in range(-9, 10):
				var mid := foot + Vector3(x * 0.02, 0, z * 0.02) * (1.0 if k % 2 == 0 else 2.0)
				_ray_both(res, kind, mid + Vector3.UP * (1.45 if k % 2 == 0 else 2.2), mid + Vector3.UP * 0.2)   # (from under the halo: that is a ring, its solid a disc)
	look.free()
	for kind: String in res:
		var r: Array = res[kind]   # [both, further apart than 3 cm, only drawn, only solid, most apart]
		var n: int = r[0] + r[2] + r[3]
		check(r[0] > 500 and r[1] < n * 0.09 and r[2] < n * 0.09 and r[3] < n * 0.06, "a %s pillar is solid as it is drawn: %d rays meet both, %d of them over 3 cm apart (%.1f cm at most: a barb), %d only the look, %d only the solid" % [kind, r[0], r[1], r[4] * 100.0, r[2], r[3]])


func _ray_both(res: Dictionary, kind: String, a: Vector3, b: Vector3) -> void:
	if not res.has(kind):
		res[kind] = [0, 0, 0, 0, 0.0]
	var drawn := space().intersect_ray(PhysicsRayQueryParameters3D.create(a, b, DRAWN))
	var solid := space().intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	if drawn.is_empty() and solid.is_empty():
		return
	if drawn.is_empty() or solid.is_empty():
		res[kind][3 if drawn.is_empty() else 2] += 1
		return
	var off: float = (drawn["position"] as Vector3).distance_to(solid["position"])
	res[kind][0] += 1
	res[kind][1] += int(off > 0.03)
	res[kind][4] = maxf(res[kind][4], off)


# ---------------------------------------------------------------- walked into, shoved at

const LOOKS := ["angel", "demon", "crate", "barrel", "furniture/chair_A", "pumpkin", "books", "bench"]


func _walked_into() -> void:
	for who: String in LOOKS:
		var stay := 0
		var least := INF
		_in_most = 0
		for k in 4:
			for from: float in [2.9, 0.35]:   # (at it from outside, and from the middle)
				for run: bool in [false, true]:
					stand(who, out_from(k) * from + Vector3(0, 0.02 if from > 2.0 else TOP + 0.02, 0), 0.4)
					await frames(4)
					walk(out_from(k) * (-1.0 if from > 2.0 else 1.0), {"run": run})
					_in_for = 0
					for i in 50:
						await physics_frame
						_look_in()
						least = minf(least, Vector2(p.global_position.x - Shrine.pillar_at(k).x, p.global_position.z - Shrine.pillar_at(k).z).length())
					p.test_input = {}
					await frames(20)
					_look_in()
					stay = maxi(stay, _in_deep)
		var own: bool = who in ["angel", "demon"]
		check(stay <= (0 if own else DEEP) and _in_most <= (0 if own else SHORT) and least < 1.0 and least > 0.1, "%s walks and runs at each pillar from both sides: it stops them (%d cm in at rest, deeper than %d cm for %d steps on the way), their middle %.2f m from the pillar's at the nearest" % [who, stay, DEEP, _in_most, least])


# [where it ends (its middle), how deep in a pillar it was: [at the most, at the end, how many looks]] of a real one, and of a player who is one.
func _shove(type: String, at: Vector3, push: Vector3, ours: bool) -> Array:
	var h := PropLib.dims(type) * 0.5
	var round_one: bool = PropLib.TYPES[type].get("round", false)
	var into := [0, 0, 0]
	stand("demon", Vector3(20, 0.02, 0))
	var it: Node3D = null
	if ours:
		stand(type, at)
		await frames(2)
		main._shove_disguise(p, push)
	else:
		main._spawn_prop(type, at, Vector3.ZERO)
		it = main.props[-1]
		await frames(2)
		main.knock_prop(it.get_meta("prop_index"), push)
	var mid := Vector3.ZERO
	for i in 120:
		await physics_frame
		var is_at: Array = my_shape() if ours else [PropLib.make_shape(type), it.global_transform * Transform3D(Basis(), Vector3(0, h.y, 0))]
		mid = is_at[1].origin
		if i % 4 == 3:
			into[1] = how_deep(is_at[0], Transform3D(Basis(), mid) if round_one else is_at[1])
			into[0] = maxi(into[0], into[1])
			into[2] += int(into[1] > 0)
	if it != null:
		it.free()
	return [mid, into]


# A real one and a player who is one, shoved at a pillar: it takes both as any thin post does. (The two may end some way apart at any edge or post:
# that was so before, and these don't make it worse.)
func _shoved() -> void:
	for type: String in ["crate", "barrel", "furniture/chair_A", "pumpkin", "books", "bench"]:
		var h := PropLib.dims(type) * 0.5
		var bad := []
		var most := [0.0, 0.0]
		for k: int in [0, 1]:
			for inside: bool in [true, false]:   # (from the middle of the shrine outward; over the floor from outside)
				for v: float in ([1.5, 3.0] if inside else [3.0]):
					var way := out_from(k) * (1.0 if inside else -1.0)
					var at := Vector3(0, TOP, 0) if inside else out_from(k) * (1.45 + 0.45 + maxf(h.x, h.z) * 1.45)
					var off := []
					var rest := []
					for posts: bool in [false, true]:
						_posts(posts)
						await frames(2)
						var real: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), false)
						var ours: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), true)
						off.append((real[0] as Vector3).distance_to(ours[0]))
						rest.append([real[1][1], ours[1][1]])
						most[int(posts)] = maxf(most[int(posts)], off[-1])
					if off[0] > off[1] + 0.06 or rest[0][0] > maxi(rest[1][0], DEEP) or rest[0][1] > maxi(rest[1][1], DEEP):
						bad.append("pillar %d, %s, %.1f m/s: %.2f m apart (at a post %.2f), %s cm in one at rest (in a post %s)" % [k, "outward" if inside else "inward", v, off[0], off[1], rest[0], rest[1]])
		_posts(false)
		check(bad.is_empty(), "a %s shoved at a pillar, a real one and a player who is one: just as at any thin post (%.2f m apart at most, there %.2f) %s" % [type, most[0], most[1], bad])


# (--posts) The same walks and shoves at the pillars, at plain posts, and with neither: what is theirs, and what is any thin post's?
func _beside_posts() -> void:
	for who: String in LOOKS + ["dungeon/keg", "pool_float_pink"]:
		for posts: bool in [false, true]:
			_posts(posts)
			var deep := {}
			var longest := 0
			for k in 4:
				for from: float in [2.9, 0.35]:
					for run: bool in [false, true]:
						stand(who, out_from(k) * from + Vector3(0, 0.02 if from > 2.0 else TOP + 0.02, 0), 0.4)
						await frames(4)
						walk(out_from(k) * (-1.0 if from > 2.0 else 1.0), {"run": run})
						var on := 0
						for i in 50:
							await physics_frame
							var d := how_deep(my_shape()[0], my_shape()[1])
							deep[d] = deep.get(d, 0) + 1
							on = on + 1 if d > 0 else 0
							longest = maxi(longest, on)
			print("WALK %s %s: %s, %d frames running at the longest" % [who, "posts" if posts else "pillars", deep, longest])
	for type: String in ["crate", "barrel", "furniture/chair_A", "books", "bench"]:
		var h := PropLib.dims(type) * 0.5
		for inside: bool in [true, false]:
			for v: float in ([1.5, 3.0] if inside else [3.0]):
				for k: int in [0, 1]:
					var way := out_from(k) * (1.0 if inside else -1.0)
					var at := Vector3(0, TOP, 0) if inside else out_from(k) * (1.45 + 0.45 + maxf(h.x, h.z) * 1.45)
					var said := ""
					for what: String in ["pillars", "posts", "nothing"]:
						_posts(what == "posts")
						if what == "nothing":
							for e: Array in pillars(main.shrine):
								e[1].disabled = true
						await frames(2)
						var real: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), false)
						var ours: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), true)
						said += " | %s %.2v/%.2v apart %.2f, in one %s / %s" % [what, real[0], ours[0], (real[0] as Vector3).distance_to(ours[0]), real[1], ours[1]]
					print("SHOVE %s pillar %d %s %.1f m/s%s" % [type, k, "outward" if inside else "inward", v, said])
	_posts(false)


func _on_flat() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.1
	c.height = 1.32
	cs.shape = c
	body.add_child(cs)
	main.world_root.add_child(body)
	body.global_position = Vector3(-12, 0.66, 0)
	for type: String in ["crate", "barrel", "furniture/chair_A", "books", "bench"]:
		var h := PropLib.dims(type) * 0.5
		for turn: float in [0.0, PI * 0.25]:
			for there: bool in [false, true]:
				cs.disabled = not there
				var way := Vector3.RIGHT.rotated(Vector3.UP, turn)
				var at := Vector3(-12, 0, 0) - way * (0.45 + maxf(h.x, h.z) * 1.45)
				await frames(2)
				var said := ""
				for v: float in [1.5, 3.0]:
					var real: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), false)
					var ours: Array = await _shove(type, at, way * v * PropLib.shove_mass(type), true)
					said += " | %.1f m/s: real went %.2f, ours %.2f, apart %.2f" % [v, (real[0] - at).dot(way), (ours[0] - at).dot(way), (real[0] as Vector3).distance_to(ours[0])]
				print("FLAT %s turned %d, %s%s" % [type, roundi(rad_to_deg(turn)), "post " if there else "clear", said])
	# step by step, at pillar 0 from outside
	for type: String in ["barrel", "crate"]:
		var h := PropLib.dims(type) * 0.5
		var at := out_from(0) * (1.45 + 0.45 + maxf(h.x, h.z) * 1.45)
		for there: bool in [false, true]:
			for e: Array in pillars(main.shrine):
				e[1].disabled = not there
			await frames(2)
			var push := out_from(0) * -3.0 * PropLib.shove_mass(type)
			stand("demon", Vector3(20, 0.02, 0))
			main._spawn_prop(type, at, Vector3.ZERO)
			var it: Node3D = main.props[-1]
			await frames(2)
			main.knock_prop(it.get_meta("prop_index"), push)
			var a := []
			for i in 60:
				await physics_frame
				if i % 5 == 0:
					a.append("%.2f" % it.global_position.dot(out_from(0)))
			it.free()
			stand(type, at)
			await frames(2)
			main._shove_disguise(p, push)
			var b := []
			for i in 60:
				await physics_frame
				if i % 5 == 0:
					b.append("%.2f(%s)" % [p.global_position.dot(out_from(0)), "%.2f" % p._shove._prop.global_position.dot(out_from(0)) if p._shove != null else "-"])
			print("TRACE %s %s\n  real %s\n  ours (its stand-in) %s" % [type, "pillar" if there else "nothing", " ".join(a), " ".join(b)])


# ---------------------------------------------------------------- shots, the camera

func look_at_point(to: Vector3) -> void:
	for i in 3:
		var d: Vector3 = to - p.camera.global_position
		p.rotation.y = 0.0
		p.pivot.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-d.x, -d.z), 0)
		p.camera.force_update_transform()


func _shots() -> void:
	var Shot: GDScript = load("res://scripts/projectile.gd")
	var bad := []
	var by := 0
	for k in 4:
		for y: float in [0.6, 1.1, 1.52]:
			stand("angel", out_from(k) * 5.0 + Vector3(0, 0.02, 0))
			main.role = "angel"
			p.first_person["angel"] = true
			p._apply_camera()
			await frames(10)
			look_at_point(Shrine.pillar_at(k) + Vector3(0, y - 0.25, 0))
			p._shoot()
			var last := Vector3.INF
			var it: Node3D = null
			for c in p.get_parent().get_children():
				if c.get_script() == Shot:
					it = c
			for i in 60:
				if not is_instance_valid(it) or it.is_queued_for_deletion() or not it.visible:
					break
				last = it.global_position
				await physics_frame
			var gone := out_from(k).dot(last)
			by += int(gone > 1.3)
			if gone < 1.3:
				bad.append([k, y, last])
			await frames(20)
	p.first_person["angel"] = false
	p._apply_camera()
	main.role = "demon"
	check(bad.is_empty() and by == 12, "twelve throws at the pillars all end at one %s" % [bad])


func _camera() -> void:
	var worst := 0.0
	for k in 4:
		var out := out_from(k)
		stand("demon", out * (1.45 + 0.75) + Vector3(0, 0.02, 0))
		await frames(5)
		p.pivot.rotation = Vector3(-0.05, atan2(-out.x, -out.z), 0)   # (looking away from the shrine: the pillar is right behind)
		await frames(60)
		var cam: Vector3 = p.camera.global_position
		var foot := Shrine.pillar_at(k)
		var ball := SphereShape3D.new()
		ball.radius = 0.05
		worst = maxf(worst, float(in_one(ball, Transform3D(Basis(), cam))))
		var line := space().intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.4, cam, 1, [p.get_rid()]))
		worst = maxf(worst, float(not line.is_empty()))
		check(Vector2(cam.x - foot.x, cam.z - foot.z).length() < 1.2 or Vector2(cam.x, cam.z).length() > 0.0, "(pillar %d behind us: the camera hangs %.2f m from it)" % [k, Vector2(cam.x - foot.x, cam.z - foot.z).length()])
	check(worst == 0.0, "the camera is never in a pillar, nor is one between it and us")


# ---------------------------------------------------------------- nobody is stuck

# Of eight ways to walk off from here, jumping, how many get us a meter away?
func _ways_off(from: Vector3) -> int:
	var out := 0
	for t in 8:
		p.global_position = from
		p.velocity = Vector3.ZERO
		p.test_input = {}
		await frames(3)
		for i in 60:
			walk(Vector3.RIGHT.rotated(Vector3.UP, TAU * t / 8.0), {"jump": i % 20 == 2})
			await physics_frame
			_sane("off %.2v, way %d" % [from, t])
			if Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length() > 1.0:
				out += 1
				break
	return out


func _on_top() -> void:
	for who: String in ["angel", "demon", "crate", "pumpkin", "books", "furniture/chair_A", "barrel"]:
		var few := 8
		var into := 0
		var where := ""
		for k: int in [0, 1]:
			for off: Vector3 in [Vector3.ZERO, Vector3(0.12, 0, 0.06), out_from(k) * -0.42, out_from(k) * 0.3]:   # (on it; and let down beside it, on the steps)
				var on := off.length() < 0.2
				stand(who, Shrine.pillar_at(k) + off + Vector3(0, 2.1 if on else 0.2, 0))
				await frames(80)
				into += int(am_in_one())
				var n: int = await _ways_off(p.global_position)
				if n < few:
					few = n
					where = "pillar %d, %.2v off, at %.2v" % [k, off, p.global_position]
		check(few >= 2 and into == 0, "%s let down on a pillar and close beside it: gets off again %d of 8 ways at the least (%s), never in it (%d)" % [who, few, where, into])


# In between every two pillars, and as the biggest things that fit.
func _between() -> void:
	var wide := []
	for t: String in PropLib.scatter_names():
		var d := PropLib.dims(t)
		if minf(d.x, d.z) > 1.5 and t.find("@") < 0:
			wide.append("%s %.2f" % [t, minf(d.x, d.z)])
	print("(props over 1.5 m on their narrow side, the pillars being 1.75 m apart at their feet: %s)" % ", ".join(wide))
	var big := []
	for t: String in PropLib.scatter_names():
		var d := PropLib.dims(t)
		if minf(d.x, d.z) > 0.95 and minf(d.x, d.z) < 1.5 and maxf(d.x, d.z) < 1.7:
			big.append([minf(d.x, d.z), t])
	big.sort()
	for who: String in ["angel", "demon"] + big.slice(-4).map(func(e: Array) -> String: return e[1]):
		var got := 0
		_in_most = 0
		var wrong := []
		for t in 4:
			stand("demon", Vector3(20, 0.02, 0))
			for q in main.props:   # (what the last one left there)
				if is_instance_valid(q):
					q.free()
			main.props.clear()
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * t / 4.0)
			stand(who, out * 3.4 + Vector3(0, 0.02, 0))
			await frames(4)
			walk(-out)
			_in_for = 0
			for i in 200:
				await physics_frame
				_look_in()
				if p.global_position.dot(out) < 0.2:
					got += 1
					break
			if who in ["angel", "demon"]:
				continue
			# (the demon leaves the prop there, uses the shrine and walks out)
			p.test_input = {}
			p.unpossess()
			await frames(20)
			if am_in_one():
				wrong.append("comes out in a pillar")
			main._try_open_shrine()
			if not main.shrine_panel.visible:
				wrong.append("can't use it from %.2v" % p.global_position)
			main._close_shrine()
			var ways: int = await _ways_off(p.global_position)
			if ways < 2:
				wrong.append("%d ways off" % ways)
		check(got == 4 and _in_most <= (0 if who in ["angel", "demon"] else SHORT) and wrong.is_empty(), "%s%s walks in between any two pillars to the middle (%d of 4), deeper than %d cm in one for %d steps at the most, and the shrine works from there %s" % [who, "" if who in ["angel", "demon"] else " (%.2f m wide)" % minf(PropLib.dims(who).x, PropLib.dims(who).z), got, DEEP, _in_most, wrong])


func _used() -> void:
	var bad := []
	for who: String in ["angel", "demon"]:
		for k in 4:
			for r: float in [0.0, 0.95, 2.05]:
				stand(who, out_from(k) * r + Vector3(0, 0.4 if r < 2.0 else 0.02, 0))
				main.role = who
				await frames(15)
				main._try_open_shrine()
				if not main.shrine_panel.visible or am_in_one():
					bad.append([who, k, r])
				main._close_shrine()
	main.role = "demon"
	check(bad.is_empty(), "the shrine opens in its middle and on both sides of every pillar, for both %s" % [bad])


# ---------------------------------------------------------------- every map we ship

func _map_files(dir: String) -> Array:
	var out: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_map_files(dir.path_join(d)))
	return out


# Everything but the shrine that is in one of its pillars: [name of what it is, pillar].
static func standing_in(shrine: Node3D) -> Array:
	var out := []
	for e: Array in pillars(shrine):
		var cs: CollisionShape3D = e[1]
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.transform = cs.global_transform
		q.collision_mask = 0xFFFFFFFF
		q.exclude = [(cs.get_parent() as CollisionObject3D).get_rid()]
		for hit in cs.get_world_3d().direct_space_state.intersect_shape(q, 8):
			var n: Node = hit["collider"]
			if n is Area3D:
				continue
			out.append([str(n.get_meta("prop_type", n.name)), e[0]])
	return out


# A cut-out of each map: what is within 8 m of its shrine (and big pieces reaching in), then a round's props dealt on it.
func _maps() -> void:
	var files := _map_files("res://maps")
	for path: String in files:
		var m: Dictionary = MapData.load_file(path)
		var s: Array = m["pieces"].filter(func(q: Dictionary) -> bool: return q["type"] == "shrine")
		if s.is_empty():
			check(false, "%s has no shrine" % path.get_file())
			continue
		var at := MapData.vec(s[0]["pos"])
		m["pieces"] = m["pieces"].filter(func(q: Dictionary) -> bool:
			var pos := MapData.vec(q["pos"])
			var big := 0.0
			if q["type"] in ["block", "cylinder", "ground", "ice", "sidewalk", "water"] and q.has("size"):
				big = MapData.vec(q["size"]).length() * 0.5
			elif q["type"] == "building":
				big = 3.0
			return q["type"] in ["shrine", "angel_spawn", "demon_spawn"] or Vector2(pos.x - at.x, pos.z - at.z).length() < 8.0 + big)
		main.load_map(m)
		await frames(3)
		var early := standing_in(main.shrine)
		main.role = "angel"
		main.start_practice()
		await frames(30)
		var late := standing_in(main.shrine)
		var starts := []
		for side: String in ["angel", "demon"]:
			for i in 10:
				var q: Vector3 = main.spawn_point(side, i)
				if Vector2(q.x - at.x, q.z - at.z).length() < 2.6 and absf(q.y - at.y) < 3.0:
					starts.append([side, i])
		check(early.is_empty() and late.is_empty() and starts.is_empty(), "%s: nothing stands in its shrine's pillars, as it loads and with a round's %d props dealt, and nobody starts there %s" % [path.get_file(), main.props.size(), [early, late, starts] if early.size() + late.size() + starts.size() > 0 else ""])
	check(files.size() >= 15, "(%d maps)" % files.size())
