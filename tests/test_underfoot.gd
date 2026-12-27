# Small loose things give way to whoever walks into them (Dec 26: a fiddle on the floor of a doorway stopped people, "especially
# as an angel"). An angel's body is round at the bottom: what it meets 12 to 18 cm up (a demon's, 8 to 12) it meets at a slant,
# too steep to walk up and, till then, too flat to count as running into it. A real prop and a disguise give way the same.
#   godot --headless --fixed-fps 60 -s res://tests/test_underfoot.gd [-- --all]   (--all: every loose thing lower than 35 cm, slow)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const SOME := ["band_violin", "books", "furniture/book_set", "dungeon/plate", "band_trumpet", "dungeon/bottle_A_green", "pumpkin"]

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


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(26)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func body(role: String, at: Vector3) -> void:
	p.unpossess()
	p.test_input = {}
	if p.role != role:
		p.set_role(role)
	p.velocity = Vector3.ZERO
	p.rotation = Vector3.ZERO
	p.global_position = at
	p._bump_ready.clear()


# How far `role` gets in `steps` from 1.2 m off, walking over a `type` ("" nothing) that is real, or a demon who looks like it;
# and how far the thing went.
func walk(role: String, type: String, bot: bool, at: Vector3, way: Vector3, turn: float, steps := 60, off := 1.2) -> Array:
	var it: Node3D = null
	body(role, at + Vector3(0, 0.02, 30))
	if type != "" and bot:
		main._spawn_bot(type, at)
		it = main.demon_targets().back()
		it.quiet = true
		it.rotation.y = turn
		it._fidget_timer = 1000.0
	elif type != "":
		main._spawn_prop(type, at, Vector3(0, turn, 0))
		it = main.props[-1]
	await frames(2)
	body(role, at - way * off + Vector3.UP * 0.02)
	await frames(3)
	var from: Vector3 = p.global_position
	var dir: Vector3 = p.move_basis().inverse() * way
	p.test_input = {"dir": Vector2(dir.x, dir.z).normalized()}
	for i in steps:
		await physics_frame
		# (the bump timer goes by the PC's clock, and a test runs faster than that)
		if i % 21 == 20:
			p._bump_ready.clear()
	p.test_input = {}
	var got: float = (p.global_position - from).dot(way)
	var went := 0.0
	if it != null:
		went = Vector2(it.global_position.x - at.x, it.global_position.z - at.z).length()
		it.free()
	return [got, went]


func _run() -> void:
	await frames(3)
	main.load_map(MapData.clean({"name": "Floor", "size": 45, "ceiling": 30, "random_props": 0, "pieces": [
			{"type": "demon_spawn", "pos": [0, 0.1, 35]}, {"type": "angel_spawn", "pos": [0, 0.1, -35]},
			{"type": "building", "kind": "music", "look": 1, "pos": [0, 0, -20]}]}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	main.time_left = 100000.0
	main.rescue_off = true
	for b in main.demon_targets():
		b.queue_free()
	p = main.player
	await frames(30)
	var types: Array = SOME.filter(func(t: String) -> bool: return PropLib.TYPES.has(t))
	if "--all" in OS.get_cmdline_user_args():
		types = PropLib.TYPES.keys().filter(func(t: String) -> bool: return PropLib.height(t) < 0.35 and not PropLib.is_fixed(t))
	var free := {}
	for role: String in ["angel", "demon"]:
		free[role] = (await walk(role, "", false, Vector3.ZERO, Vector3.FORWARD, 0.0))[0]
	print("free: ", free)
	var held := []
	for type: String in types:
		for role: String in ["angel", "demon"]:
			var a: Array = await walk(role, type, false, Vector3.ZERO, Vector3.FORWARD, 0.4)
			var b: Array = await walk(role, type, true, Vector3.ZERO, Vector3.FORWARD, 0.4)
			var ok: bool = a[0] > free[role] * 0.6 and b[0] > free[role] * 0.6 and absf(a[0] - b[0]) < 0.25 and absf(a[1] - b[1]) < 0.25
			var said := "%s over a %s (%.2f m high): %.1f of %.1f m, it goes %.1f m; over one that is a demon %.1f m, %.1f m" % [role, type, PropLib.height(type), a[0], free[role], a[1], b[0], b[1]]
			if types.size() < 20:
				check(ok, said)
			elif not ok:
				held.append(said)
	if types.size() >= 20:
		for s in held:
			print("      ", s)
		check(held.is_empty(), "%d kinds of low thing, %d walks that differ or are held up" % [types.size(), held.size()])
	# ---- the fiddle in the music store's doorway, however it lies, going in and coming out
	for spot: Array in [["inside the door", Vector3(0, 0.15, -20 + 4.05)], ["on the doorstep", Vector3(0, 0.1, -20 + 4.8)]]:
		await _doorway(spot[0], spot[1])
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _doorway(where: String, at: Vector3) -> void:
	for role: String in ["angel", "demon"]:
		for way: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
			var clear: float = (await walk(role, "", false, at, way, 0.0, 75))[0]
			var slow := []
			var worst := INF
			for turn: float in [0.0, 0.8, 1.6, 2.4]:
				for side: float in [-0.3, 0.0, 0.3]:
					var a: Array = await walk(role, "band_violin", false, at + Vector3(side, 0, 0), way, turn, 75)
					worst = minf(worst, a[0])
					if a[0] < clear * 0.6:
						slow.append("turned %.1f, %.1f aside: %.1f m" % [turn, side, a[0]])
			check(slow.is_empty(), "%s %s the music store over a fiddle %s: %.1f m at least, %.1f with nothing there %s" % [role, "into" if way == Vector3.FORWARD else "out of", where, worst, clear, slow])
