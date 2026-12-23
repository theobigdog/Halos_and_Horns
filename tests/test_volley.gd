# The volleyball nets (Dec 22; volley_net.gd): a ball thrown at the net drops off it on its own side and none lies on the
# tape; a rolling one, a demon and a ducking angel go under; an angel on foot is stopped, or walks round the stanchion;
# both courts are walked onto from every side; and what stands on a court stands on its floor.
#   godot --headless --fixed-fps 60 -s res://tests/test_volley.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Knock = preload("res://scripts/knock.gd")
const VN = preload("res://scripts/volley_net.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")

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
					for i in 150:
						await physics_frame
						var c := n.global_position + Vector3.UP * PropLib.height(t) * 0.5
						if c.y > top - VN.DEEP and absf(c.x) < 4.0:
							nearest = minf(nearest, c.z * side)
							through = through or c.z * side < r * 0.5
					if through or n.global_position.y > fl + 0.2:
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
				await frames(200)
				if n.global_position.y > fl + 0.2:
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
		for i in 200:
			await physics_frame
			over = over or (v != Vector3.ZERO and player.global_position.y > top - VN.DEEP and player.global_position.z < 0.0)
		if over or player.global_position.y > fl + 0.2:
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
