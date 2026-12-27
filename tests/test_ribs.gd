# Nobody gets stuck between two ribs of the giant rib cage (Dec 26, Lava Swamp): whoever gets into a gap gets through or back out of it.
# The real player, as an angel, a demon and a few props, sent at every gap from both sides, and wherever they end up held, out again.
# The barrel as often as a body: on its side it is the one that jams, and with a quarter of the tries it passed by luck.
#   godot --headless --fixed-fps 60 -s res://tests/test_ribs.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Unstick = preload("res://scripts/unstick.gd")
const HALF := Vector2(3.67, 5.58)   # m: half the cage's width and length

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


func go(way: Vector3) -> void:
	var d: Vector3 = p.move_basis().inverse() * way
	p.test_input = {"dir": Vector2(d.x, d.z).normalized()}


# Held here: does no way at all get it 0.3 m on in 0.75 s? (The help it gets by itself, wriggle, counts.)
func held_fast() -> bool:
	var at: Vector3 = p.global_position
	for k in 8:
		p.global_position = at
		p.velocity = Vector3.ZERO
		p._struggled = 0.0
		go(Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)))
		for i in 45:
			await physics_frame
			if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > 0.3:
				return false
	return true


func _run() -> void:
	await frames(3)
	# (one on the bare floor as on Lava Swamp, sunk 10 cm, and one flush)
	main.load_map(MapData.clean({"name": "Ribs", "size": 45, "ceiling": 30, "random_props": 0, "pieces": [
			{"type": "demon_spawn", "pos": [0, 0.1, 35]}, {"type": "angel_spawn", "pos": [0, 0.1, -35]},
			{"type": "building", "kind": "bone_ribcage", "look": 1, "pos": [-15, 0.1, 0]}, {"type": "building", "kind": "bone_ribcage", "look": 1, "pos": [15, 0, 0]}]}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	main.time_left = 100000.0
	main.rescue_off = true
	for b in main.demon_targets():
		b.queue_free()
	p = main.player
	await frames(5)
	var world: World3D = main.get_world_3d()
	for who: String in ["angel", "demon", "barrel", "lamp", "crate"]:
		p.unpossess()
		p.global_position = Vector3(0, 0.02, 20)
		p.set_role("angel" if who == "angel" else "demon")
		if PropLib.TYPES.has(who):
			p.force_possess(who)
		var runs := 0
		var in_notch := 0
		var stuck := []
		for cage: Vector3 in [Vector3(-15, 0, 0), Vector3(15, 0, 0)]:
			for side: float in [-1.0, 1.0]:
				for from_in: bool in [true, false]:
					for iz in range(-24, 25):
						if not who in ["angel", "demon", "barrel"] and iz % 2 == 1:
							continue
						var at := cage + Vector3(side * (1.6 if from_in else HALF.x + 0.9), 0.02, iz * 0.2)
						var body: Array = [p.shape_node.shape, Transform3D(p.shape_node.global_basis, p.shape_node.global_position - p.global_position)]
						if not Unstick.fits(world.direct_space_state, body[0], body[1], at, [p.get_rid()]):
							continue
						for slant: float in ([-0.6, 0.0, 0.6] if who in ["angel", "demon", "barrel"] else [0.0]):
							p.global_position = at
							p.velocity = Vector3.ZERO
							p._struggled = 0.0
							var way := Vector3(side if from_in else -side, 0, slant).normalized()
							go(way)
							var still := 0
							for i in 60:
								var was: Vector3 = p.global_position
								await physics_frame
								still = still + 1 if was.distance_to(p.global_position) < 0.002 else 0
								if still > 3 or (p.global_position - at).dot(way) > 4.0:
									break
							runs += 1
							if still > 3 and Unstick.wedged(world, body[0], body[1], p.global_position, [p.get_rid()]):
								in_notch += 1
								var spot: Vector3 = p.global_position - cage
								if await held_fast():
									stuck.append(spot.snapped(Vector3.ONE * 0.01))
		p.test_input = {}
		check(runs > 100 and stuck.is_empty(), "%s sent at the gaps %d times: caught in a notch %d times, and stuck there %d times %s" % [who, runs, in_notch, stuck.size(), stuck.slice(0, 6)])
	# held where there is no way out near by: that is looked for a few times, and then no more till they have moved (each look is some 480 queries)
	p.unpossess()
	p.set_role("demon")
	p.force_possess("crate")
	var sides := []
	for s: float in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var its := CollisionShape3D.new()
		its.shape = BoxShape3D.new()
		its.shape.size = Vector3(1, 6, 6)
		wall.add_child(its)
		main.round_root.add_child(wall)
		wall.global_position = Vector3(s * (0.5 + p.shape_node.shape.size.x * 0.5 - 0.02), 3, 20)
		sides.append(wall)
	p.global_position = Vector3(0, 0.02, 20)
	p.velocity = Vector3.ZERO
	p._clear_at.clear()
	p._ended_at = p.global_position
	p._struggled = 0.0
	go(Vector3(0, 0, -1))
	await frames(90)
	var there: Vector3 = p.global_position
	var before := Time.get_ticks_usec()
	Unstick.wriggle(p, p.shape_node, Vector3(0, 0, -1), p._clear_at)
	before = Time.get_ticks_usec() - before
	check(p._struggled > 1.0 and there.distance_to(Vector3(0, 0, 20)) < 0.1 and p._no_way == p.WRIGGLE_TRIES, "a crate held fast in a slot with no way out near by looks for one %d times, and no more (%.1f ms a time)" % [p._no_way, before / 1000.0])
	p.global_position.z += 0.05
	await frames(60)
	check(p._no_way == p.WRIGGLE_TRIES and p._no_way_at.distance_to(there) > 0.04, "...and once it has been moved a little it is looked for again (%.2f m on)" % p._no_way_at.distance_to(there))
	p.test_input = {}
	for wall: Node in sides:
		wall.queue_free()
	await frames(3)
	# and up against a wall, or in its corner with the floor, nobody hops about
	for who: String in ["angel", "demon", "crate", "barrel"]:
		p.unpossess()
		p.set_role("angel" if who == "angel" else "demon")
		if PropLib.TYPES.has(who):
			p.force_possess(who)
		p.global_position = Vector3(0, 0.02, -43.0)
		p.velocity = Vector3.ZERO
		await frames(10)
		go(Vector3(0.0, 0.0, -1.0))
		await frames(80)
		var low := INF
		var high := -INF
		for i in 90:
			await physics_frame
			low = minf(low, p.global_position.y)
			high = maxf(high, p.global_position.y)
		p.test_input = {}
		check(p._struggled > 0.3 and high - low < 0.002, "%s pushing at the map's wall stays put (%.4f m up and down)" % [who, high - low])
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)
