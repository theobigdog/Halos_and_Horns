# The volleyball nets (Dec 22; volley_net.gd): a ball thrown at the net drops off it on its own side and none lies on the
# tape; a rolling one, a demon and a ducking angel go under; an angel on foot is stopped, or walks round the stanchion;
# both courts are walked onto from every side; what stands on a court stands on its floor, and no random prop stands sunk in
# one; and a throw, the crosshair and the camera go through the net, a knocked crate doesn't. At any size (Dec 24): nothing
# is stretched, its box is what the size says, and all of the above goes by the net and the floor as they are then.
#   godot --headless --fixed-fps 60 -s res://tests/test_volley.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Knock = preload("res://scripts/knock.gd")
const VN = preload("res://scripts/volley_net.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")
const NetGame = preload("res://scripts/net_game.gd")

const BALLS := ["sport_basketball", "sport_beachball", "snowball_small"]

var main: Node
var player: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func start(pieces: Array) -> void:
	main.load_map(MapData.clean({"size": 60, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)


func loose(t: String, at: Vector3, v := Vector3.ZERO) -> Node3D:   # (its middle at `at`)
	main._spawn_prop(t, at - Vector3.UP * PropLib.height(t) * 0.5, Vector3.ZERO)
	var p: Node3D = main.props[-1]
	p.global_position = at - Vector3.UP * PropLib.height(t) * 0.5
	Knock.on(main, p, main.props.size() - 1).vel = v
	return p


# (Dec 29: balls bounce on for a while. So not where it is after a time, but how far down its foot got: one that lies on the tape never gets to the floor.)
func lowest(n: Node3D, for_frames: int) -> float:
	var low := INF
	for i in for_frames:
		await physics_frame
		low = minf(low, n.global_position.y)
	return low


func gone(n: Node3D) -> void:
	n.global_position += Vector3(0, -60, 0)
	var k := n.get_node_or_null("Knock")
	if k:
		k.free()


func walk(from: Vector3, dir: Vector2, n: int, more := {}) -> Vector3:
	player.unpossess()
	player.test_input = {}
	player.global_position = from
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	await frames(12)
	var how := {"dir": dir}
	how.merge(more)
	player.test_input = how
	await frames(n)
	player.test_input = {}
	return player.global_position


func _run() -> void:
	await frames(5)
	var bad := []
	for kind: String in VN.KINDS:
		if not HB.KINDS.has(kind) or Looks.names(kind).size() != VN.looks(kind).size() or VN.looks(kind).size() > 4:
			bad.append(kind)
		for look in VN.looks(kind).size():
			var n := HB.make(kind, look)
			if n.get_node_or_null("Head") == null or not n.has_meta("hoop"):
				bad.append("%s %d" % [kind, look])
			n.free()
	check(bad.is_empty(), "three nets in Creative, every look builds %s" % [bad])
	var m: Dictionary = MapData.clean({"size": 40, "pieces": [{"type": "building", "kind": "volley_gym", "pos": [0, 0, 0], "look": 3}]})
	var kept: Array = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == "volley_gym")
	check(kept.size() == 1 and int(kept[0].get("look", 0)) == 3, "a map keeps its look %s" % [kept])

	for kind: String in VN.KINDS:
		await start([{"type": "building", "kind": kind, "pos": [0, 0, 0], "rot": [0, 0, 0]}])
		await _balls(kind)
		await _people(kind)
	await _turned()
	await _stands()
	await _scatter()
	await _throws()
	await _bodies()
	_made_to_size()
	for e: Array in [["volley_net", 0, Vector3(1.5, 1.3, 1)], ["volley_net", 2, Vector3(0.6, 0.8, 1.4)], ["volley_sand", 1, Vector3(1.4, 1.2, 1.5)], ["volley_gym", 0, Vector3(0.6, 0.8, 0.7)]]:
		await _played_at_size(e[0], e[1], e[2])
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _balls(kind: String) -> void:
	var fl := VN.floor_y(kind)
	var top := fl + VN.TOP
	var bad := []
	var tries := 0
	for t: String in BALLS:
		var r := PropLib.half_width(t)
		for side: float in [1.0, -1.0]:
			for speed: float in [5.0, 12.0, 28.0]:
				for x: float in [0.0, 3.3]:
					tries += 1
					var n := loose(t, Vector3(x, top - 0.45, side * 2.2), Vector3(0, 1.5 if speed < 6.0 else 0.0, -side * speed))
					var through := false
					var nearest := INF
					var low := INF
					var under := false   # (it went by under the net, and may bounce up behind it. Dec 29)
					for i in 150:
						await physics_frame
						low = minf(low, n.global_position.y)
						var c := n.global_position + Vector3.UP * PropLib.height(t) * 0.5
						under = under or c.z * side < 0.0 and c.y <= top - VN.DEEP
						if under:
							break
						if c.y > top - VN.DEEP and absf(c.x) < 4.0:
							nearest = minf(nearest, c.z * side)
							through = through or c.z * side < r * 0.5
					if through or low > fl + 0.2 and not under:
						bad.append("%s %.0f m/s from %.0f: %s" % [t, speed, side, n.global_position])
					elif speed > 6.0 and nearest > r + 0.1:
						bad.append("%s %.0f m/s never got to it (%.2f)" % [t, speed, nearest])
					gone(n)
	check(bad.is_empty(), "%s: %d balls thrown at the net, none through it, all on the floor %s" % [kind, tries, bad])
	bad = []
	for t: String in BALLS:
		for z: float in [0.0, 0.02, -0.05]:
			for x: float in [0.0, 2.1, -4.0]:
				var n := loose(t, Vector3(x, top + 0.8, z))
				if await lowest(n, 200) > fl + 0.2:
					bad.append("%s %s at %s" % [t, Vector2(x, z), n.global_position])
				gone(n)
	check(bad.is_empty(), "...none stays on the tape when dropped on it %s" % [bad])
	# as a player's disguise: the same
	bad = []
	for v: Vector3 in [Vector3(0, 0, -12), Vector3.ZERO]:
		player.unpossess()
		player.global_position = Vector3(0, fl + 0.1, 6)
		player.force_possess("sport_basketball")
		await frames(2)
		player.global_position = Vector3(0.5, top - 0.6, 1.5) if v != Vector3.ZERO else Vector3(0.5, top + 0.5, 0.01)
		player.velocity = v
		var over := false
		var low := INF
		for i in 200:
			await physics_frame
			low = minf(low, player.global_position.y)
			over = over or (v != Vector3.ZERO and player.global_position.y > top - VN.DEEP and player.global_position.z < 0.0)
		if over or low > fl + 0.2:
			bad.append("%s at %s" % [v, player.global_position])
	check(bad.is_empty(), "...nor does a demon disguised as one %s" % [bad])
	player.unpossess()


func _people(kind: String) -> void:
	var fl := VN.floor_y(kind)
	player.set_role("demon")
	var to: Vector3 = await walk(Vector3(1, fl + 0.05, 1.6), Vector2(0, -1), 60)
	check(to.z < -1.0, "...a demon walks under it (%s)" % to)
	player.set_role("angel")
	to = await walk(Vector3(1, fl + 0.05, 1.6), Vector2(0, -1), 60)
	check(to.z > 0.0, "...an angel on foot is stopped (%s)" % to)
	to = await walk(Vector3(1, fl + 0.05, 1.6), Vector2(0, -1), 130, {"sneak": true})
	check(to.z < -0.5, "...one who ducks gets under (%s)" % to)
	to = await walk(Vector3(VN.post_x(kind) + 0.65, fl + 0.05, 1.6), Vector2(0, -1), 60)
	check(to.z < -1.0, "...and one who goes round the stanchion gets by (%s)" % to)
	if kind == "volley_net":
		return
	var h: Vector2 = VN._half(kind)
	var bad := []
	for who: String in ["demon", "angel"]:
		player.set_role(who)
		for e: Array in [[Vector3(2, 0.05, h.y + 2.0), Vector2(0, -1)], [Vector3(2, 0.05, -h.y - 2.0), Vector2(0, 1)],
				[Vector3(h.x + 2.0, 0.05, 5), Vector2(-1, 0)], [Vector3(-h.x - 2.0, 0.05, 5), Vector2(1, 0)]]:
			to = await walk(e[0], e[1], 70)
			var inside := absf(to.x) < h.x and absf(to.z) < h.y
			if not inside or absf(to.y - fl) > 0.03:
				bad.append("%s from %s: %s" % [who, e[0], to])
			var back: Vector3 = await walk(to + Vector3.UP * 0.02, -(e[1] as Vector2), 100)
			if absf(back.y) > 0.05:
				bad.append("%s off it: %s" % [who, back])
	check(bad.is_empty(), "...its floor is walked onto and off from every side %s" % [bad])
	player.set_role("demon")


# Turned and up on something: the ball's rules turn with it.
func _turned() -> void:
	await start([{"type": "block", "pos": [0, 0.5, 0], "size": [30, 1, 30]}, {"type": "building", "kind": "volley_net", "pos": [0, 1, 0], "rot": [0, 40, 0]}])
	var h: Node3D = get_nodes_in_group("hoop")[0]
	var b := h.global_transform.basis
	var n := loose("sport_basketball", h.global_transform * Vector3(1.0, 2.0, 2.0), b * Vector3(0, 0, -14))
	await frames(150)
	var p := h.global_transform.affine_inverse() * n.global_position
	check(p.z > 0.1 and p.y < 0.2, "turned and on a block a meter up, it stops a ball just the same (%s)" % p)


# Things on the courts, as Creative puts them there.
func _stands() -> void:
	for kind: String in ["volley_sand", "volley_gym"]:
		var fl := VN.floor_y(kind)
		await start([{"type": "building", "kind": kind, "pos": [0, 0, 0]}, {"type": "prop", "prop": "crate", "pos": [2, fl, 3]}, {"type": "prop", "prop": "sport_basketball", "pos": [-2, fl, 5]}])
		await frames(120)
		var bad := []
		for p: Node3D in main.props:
			if absf(p.global_position.y - fl) > 0.02:
				bad.append("%s %s" % [p.get_meta("prop_type"), p.global_position])
		check(main.props.size() == 2 and bad.is_empty(), "%s: a crate and a ball stand on its floor %s" % [kind, bad])


# Where the round's random props and the practice bots are put (main._random_spot): never on a court or half in its edge. They
# get the height of the ground, a demon who copies one stands on top of the floor: a sunk one would be known to be real.
func _scatter() -> void:
	for kind: String in ["volley_sand", "volley_gym"]:
		var bad := []
		for turned: float in [0.0, 35.0]:
			await start([{"type": "building", "kind": kind, "pos": [1, 0, -2], "rot": [0, turned, 0]}])
			var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
			var q := PhysicsShapeQueryParameters3D.new()
			var disc := CylinderShape3D.new()
			disc.height = 0.5
			q.shape = disc
			q.collision_mask = 1
			q.exclude = [player.get_rid()]
			main.rng.seed = 11
			for i in 4000:
				var reach: float = [0.3, 0.85, 1.4][i % 3]
				main.used_spots.clear()
				var at: Vector3 = main._random_spot(reach)
				disc.radius = reach
				q.transform.origin = at + Vector3.UP * 0.27
				if not space.intersect_shape(q, 1).is_empty():
					bad.append(at.snappedf(0.01))
		check(bad.is_empty(), "%s: of 8000 random spots none is on it or in its edge (%d: %s)" % [kind, bad.size(), bad.slice(0, 3)])
		# (a map with no free spot left puts them in its middle)
		await start([{"type": "building", "kind": kind, "pos": [0, 0, 0]}])
		main.used_spots = [[Vector2.ZERO, 500.0]]
		var last: Vector3 = main._random_spot(0.5)
		main.used_spots.clear()
		check(absf(last.y - VN.floor_y(kind)) < 0.005, "...and with no room anywhere they stand on its floor (%s)" % last)


# Its holes are 10 cm wide: an angel's throw, the crosshair and the camera go through it, and so does the host's look at a throw.
func _throws() -> void:
	await start([{"type": "building", "kind": "volley_net", "pos": [0, 0, 0]}, {"type": "block", "pos": [0, 0.9, -5], "size": [6, 1.8, 1]}])
	main._spawn_bot("crate", Vector3(0, 1.8, -5))
	var bot: Node3D = main.demon_targets()[-1]
	bot.set_process(false)   # (no hops)
	player.set_role("angel")
	player.frozen = false
	await walk(Vector3(0, 0.05, 3), Vector2.ZERO, 5)
	for first: bool in [true, false]:
		if player.first_person["angel"] != first:
			player.toggle_view()
		await frames(60)
		var on := []   # (the pitches at which the crosshair is on it: we aim at the middle of them)
		for i in 80:
			player.pivot.rotation.x = 0.35 - 0.01 * i
			await frames(2)
			if player._aim_ray(60.0).get("collider") == bot:
				on.append(player.pivot.rotation.x)
		check(not on.is_empty(), "%s person: the crosshair reaches a demon through the net" % ["first" if first else "third"])
		player.pivot.rotation.x = on[on.size() / 2] if not on.is_empty() else 0.0
		await frames(2)
		var had: int = bot.health
		player._throw_cooldown = 0.0
		player.throw_stamina = player.THROW_STAMINA_MAX
		var threw: bool = player.try_throw()
		await frames(60)
		check(threw and bot.health < had, "...and a blessing thrown there hits it (%d of %d left)" % [bot.health, had])
	var host := NetGame.new()
	host.main = main
	var bad := []
	for y: float in [1.5, 1.93, 2.4]:
		for x: float in [0.0, 1.13, -3.3]:
			for side: float in [1.0, -1.0]:
				if not host._path_clear({"origin": Vector3(x, y, side * 2.0), "vel": Vector3(0, 0, -side * 20.0), "g": 0.0}, 0.2, 0, 0):
					bad.append(Vector3(x, y, side))
	check(bad.is_empty(), "...and the host finds nothing in the way of such a throw %s" % [bad])
	check(not host._path_clear({"origin": Vector3(0, 1.0, 0), "vel": Vector3(0, 0, -20), "g": 0.0}, 0.4, 0, 0), "...but does find the wall behind it")
	host.free()
	# the camera, on the other side of the net from us
	await walk(Vector3(0, 0.05, -0.7), Vector2.ZERO, 5)
	if player.first_person["angel"]:
		player.toggle_view()
	player.pivot.rotation.x = 0.0
	await frames(90)
	var cam: Vector3 = player.camera.global_position
	check(player.cam_back > 1.5 and cam.z > 0.5 and player.spring.spring_length > player.cam_back - 0.05, "...the net doesn't push the camera in (%.2f of %.2f m)" % [player.spring.spring_length, player.cam_back])


# Bodies do meet it, a loose prop just as a demon who looks like one; low down they all go under.
func _bodies() -> void:
	await start([{"type": "building", "kind": "volley_net", "pos": [0, 0, 0]}])
	var h := PropLib.height("crate")
	var ends := []
	var n := loose("crate", Vector3(1, VN.TOP - 0.3, 1.3), Vector3(0, 0, -9))
	await frames(150)
	ends.append(n.global_position.z)
	gone(n)
	player.set_role("demon")
	player.unpossess()
	player.global_position = Vector3(1, 0.1, 4)
	player.force_possess("crate")
	await frames(2)
	player.global_position = Vector3(1, VN.TOP - 0.3 - h * 0.5, 1.3)
	player.velocity = Vector3(0, 0, -9)
	await frames(100)
	ends.append(player.global_position.z)
	check(ends.all(func(z: float) -> bool: return z > 0.2), "a crate knocked at the net is stopped by it, and so is a demon who looks like one (%s)" % [ends])
	player.global_position = Vector3(1, 0.05, 1.6)
	player.velocity = Vector3.ZERO
	await frames(5)
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(60)
	player.test_input = {}
	check(player.global_position.z < -0.5, "...who walks under it (%s)" % player.global_position)
	player.unpossess()
	player.global_position = Vector3(8, 0.1, 8)
	var bad := []
	for t: String in BALLS:
		n = loose(t, Vector3(-1, PropLib.height(t) * 0.5, 1.5), Vector3(0, 0, -7))
		await frames(100)
		if n.global_position.z > -0.5:
			bad.append("%s %s" % [t, n.global_position])
		gone(n)
	check(bad.is_empty(), "...and a rolling ball rolls under it %s" % [bad])


# ---------------------------------------------------------------- at another size than 1 (Dec 24)

func _box_of(n: Node3D, xf: Transform3D, out: Array) -> void:
	xf = xf * n.transform
	if n is MeshInstance3D:
		out.append(xf * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		if c is Node3D:
			_box_of(c, xf, out)


# What a piece is made of, for "the same as before".
func _made_of(n: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append([str(mi.name), mi.mesh, mi.material_override])
	for cs: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
		out.append([str(cs.get_parent().name), cs.shape, cs.transform])
	return out


func _made_to_size() -> void:
	for kind: String in VN.KINDS:
		check(HB.scalable(kind), "%s can be resized in Creative" % kind)
		var m: Dictionary = MapData.clean({"size": 60, "pieces": [{"type": "building", "kind": kind, "pos": [0, 0, 0], "size": [1.5, 1.2, 0.8]}, {"type": "building", "kind": kind, "pos": [0, 0, 20]}]})
		var sizes: Array = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == kind).map(func(p: Dictionary) -> bool: return p.has("size") and MapData.vec(p["size"]).is_equal_approx(Vector3(1.5, 1.2, 0.8)))
		check(sizes.count(true) == 1 and sizes.size() == 2, "...a map keeps its size, and one without stays without")
		var bad := []
		for look: int in ([0, 2] if kind == "volley_net" else [0]):
			var one: Node3D = HB.make(kind, look)
			var was := _made_of(one)
			var unit: Vector3 = VN._built(kind, look)[2]
			for s: Vector3 in [Vector3(0.25, 0.25, 0.25), Vector3(0.6, 0.8, 0.7), Vector3(1.5, 1.3, 1.5), Vector3(1, 1, 2), Vector3(3, 1, 1), Vector3(4, 4, 4)]:
				one.scale = s
				var boxes := []
				_box_of(one, Transform3D(), boxes)
				var box: AABB = boxes[0]
				for b: AABB in boxes:
					box = box.merge(b)
				var got := Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0)
				var want := unit * s
				if kind == "volley_net" and look == 0:
					want.z = unit.z   # (padded posts have nothing fore and aft to go by it)
				if absf(got.x - want.x) > 0.2 or absf(got.y - want.y) > 0.02 or (absf(got.z - want.z) > 0.2 and s.z > 0.3):
					bad.append("%s %d at %s: box %s, not %s" % [kind, look, s, got, want])
				# nothing stretched: every part as big in the world as it was made, whole squares in the net, posts and lines as ever
				for n: Node3D in one.find_children("*", "MeshInstance3D", true, false) + one.find_children("*", "StaticBody3D", true, false):
					var real: Vector3 = (one.transform * (n.get_parent() as Node3D).transform * n.transform).basis.get_scale() if n.get_parent() != one else one.scale
					if not real.is_equal_approx(Vector3.ONE):
						bad.append("%s at %s: %s is stretched %s" % [kind, s, n.name, real])
						break
				var net: MeshInstance3D = one.find_children("Mesh", "MeshInstance3D", true, false)[0]
				var wide := net.get_aabb().size.x + 0.04 - 0.1
				var deep := net.get_aabb().size.y + 0.05
				if absf(wide * 5.0 - roundf(wide * 5.0)) > 0.01 or absf(deep * 10.0 - roundf(deep * 10.0)) > 0.01:
					bad.append("%s at %s: a net of %.3f x %.3f m has part squares" % [kind, s, wide + 0.1, deep])
				var posts := 0
				for cs: CollisionShape3D in one.find_children("*", "CollisionShape3D", true, false):
					if cs.shape is BoxShape3D and cs.get_parent().name == "Body":
						var wd: Vector3 = (cs.shape as BoxShape3D).size
						posts += 1 if (is_equal_approx(wd.x, 0.23) or is_equal_approx(wd.x, 0.096) or is_equal_approx(wd.x, 0.09)) and is_equal_approx(wd.x, wd.z) else 100
				if posts != (2 if VN.beach(kind, look) else 4):
					bad.append("%s at %s: posts of another thickness" % [kind, s])
				if kind != "volley_net":
					var paint: ShaderMaterial = one.find_children("Sand*" if kind == "volley_sand" else "Gym*", "MeshInstance3D", true, false)[0].material_override
					if not (paint.get_shader_parameter("court") * 2.0 as Vector2).is_equal_approx(VN.dims(kind, look, s)["court"]):
						bad.append("%s at %s: the lines aren't round the court" % [kind, s])
			one.scale = Vector3.ONE
			if _made_of(one) != was or one.find_child("Fit", true, false) != null or not one.has_meta("hoop") or not one.is_in_group("hoop"):
				bad.append("%s %d: back at size 1 it isn't what it was" % [kind, look])
			one.free()
		check(bad.is_empty(), "%s: at any size its box is what the size says, and nothing in it is stretched %s" % [kind, bad])
	check(VN._sized.size() <= VN.KEPT and VN._cache.size() <= VN.KEPT + 11, "...and no more than %d sizes are kept (%d)" % [VN.KEPT, VN._sized.size()])


func _played_at_size(kind: String, look: int, s: Vector3) -> void:
	await start([{"type": "building", "kind": kind, "look": look, "pos": [0, 0, 0], "size": [s.x, s.y, s.z]}])
	var name := "%s at %s" % [kind, s]
	var d: Dictionary = VN.dims(kind, look, s)
	var fl := VN.floor_y(kind)
	var top: float = fl + float(d["top"])
	var deep: float = d["deep"]
	var w: float = d["w"]
	var bad := []
	for t: String in BALLS:
		var r := PropLib.half_width(t)
		for side: float in [1.0, -1.0]:
			for x: float in [0.0, w - 0.4]:   # (out to the end of a wider net, and no further than that of a narrower one)
				var n := loose(t, Vector3(x, top - deep * 0.45, side * 2.0), Vector3(0, 0.0, -side * 14.0))
				var through := false
				var nearest := INF
				var low := INF
				var under := false
				for i in 130:
					await physics_frame
					low = minf(low, n.global_position.y)
					var c := n.global_position + Vector3.UP * PropLib.height(t) * 0.5
					under = under or c.z * side < 0.0 and c.y <= top - deep
					if under:
						break
					if c.y > top - deep and absf(c.x) < w:
						nearest = minf(nearest, c.z * side)
						through = through or c.z * side < r * 0.5
				if through or low > fl + 0.2 and not under or nearest > r + 0.1:
					bad.append("%s from %.0f at x %.1f: %s, nearest %.2f" % [t, side, x, n.global_position, nearest])
				gone(n)
		# over it, a hand's breadth above the tape, and beside it, past the post: nothing in the way
		for at: Vector3 in [Vector3(0.3, top + r + 0.45, 1.5), Vector3(float(d["px"]) + r + 0.5, top - deep * 0.5, 1.5)]:
			if kind == "volley_net" and look >= 2 and at.x > 1.0:
				continue   # (its guy lines are there to see; a ball goes by them)
			var n := loose(t, at, Vector3(0, 0, -16))
			await frames(40)
			if n.global_position.z > -1.0:
				bad.append("%s stopped by nothing at %s: %s" % [t, at, n.global_position])
			gone(n)
		var on_tape := loose(t, Vector3(w * 0.6, top + 0.7, 0.01))
		if await lowest(on_tape, 200) > fl + 0.2:
			bad.append("%s lies on the tape: %s" % [t, on_tape.global_position])
		gone(on_tape)
	check(bad.is_empty(), "%s: a ball is stopped by the net there is, goes over it and round it, and none stays on the tape %s" % [name, bad])
	# feet: the net's foot is `under` up; a demon is under it if he is lower, an angel is stopped if she is higher
	var under: float = float(d["top"]) - deep
	player.set_role("angel")
	var to: Vector3 = await walk(Vector3(0.6, fl + 0.05, 1.6), Vector2(0, -1), 60)
	check((to.z > 0.0) == (under < player.BODY_HEIGHT), "...the net's foot is %.2f m up: an angel on foot %s (%s)" % [under, "is stopped" if under < player.BODY_HEIGHT else "walks under it", to])
	to = await walk(Vector3(float(d["px"]) + 0.65, fl + 0.05, 1.6), Vector2(0, -1), 60)
	check(to.z < -1.0, "...and gets by round the post (%s)" % to)
	player.set_role("demon")
	if kind == "volley_net":
		return
	var h: Vector2 = d["half"]
	bad = []
	for e: Array in [[Vector3(0.6, 0.05, h.y + 2.0), Vector2(0, -1)], [Vector3(0.6, 0.05, -h.y - 2.0), Vector2(0, 1)],
			[Vector3(h.x + 2.0, 0.05, h.y * 0.5), Vector2(-1, 0)], [Vector3(-h.x - 2.0, 0.05, h.y * 0.5), Vector2(1, 0)]]:
		to = await walk(e[0], e[1], 50)
		if absf(to.x) > h.x or absf(to.z) > h.y or absf(to.y - fl) > 0.03:
			bad.append("from %s: %s" % [e[0], to])
	check(bad.is_empty(), "...its floor is as high as ever, and walked onto from every side %s" % [bad])
	bad = []
	main.rng.seed = 7
	for i in 1500:
		main.used_spots.clear()
		var at: Vector3 = main._random_spot(0.3)
		if absf(at.x) < h.x and absf(at.z) < h.y:
			bad.append(at.snappedf(0.01))
	check(bad.is_empty(), "...of 1500 random spots none is on it (%d: %s)" % [bad.size(), bad.slice(0, 3)])
	check(VN.on_floor(kind, h - Vector2.ONE * 0.1, s) and not VN.on_floor(kind, h + Vector2.ONE * 0.1, s) and not VN.on_floor(kind, Vector2(0.0, h.y + 0.1), s), "...and whoever asks is told where its floor ends")
