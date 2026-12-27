# What stands or lies on a map's shrine is on it, not in it (Dec 26: its upper step was only drawn, so a chair knocked over up there
# lay 12 cm deep in the plate). A real prop, a player disguised as one, and a body.
#   godot --headless --fixed-fps 60 -s res://tests/test_shrine_solid.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const TOP := 0.373   # m: the rug on its upper step, as drawn
const EDGE := 0.25   # ...and its lower step
const WIDE := 1.15   # m from the middle: as far as the upper one is flat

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


# How deep the lowest corner of a box (its middle and turn) that is over the shrine is in it, by the shrine as it is drawn.
func deep(type: String, xf: Transform3D, touching := 0.0) -> float:
	var h := PropLib.dims(type) * 0.5
	var most := -INF
	for i in 9:
		for j in 9:
			for k: float in [-1.0, 1.0]:
				for ax in 3:
					var at := Vector3.ZERO
					at[ax] = k * h[ax]
					at[(ax + 1) % 3] = (i / 4.0 - 1.0) * h[(ax + 1) % 3]
					at[(ax + 2) % 3] = (j / 4.0 - 1.0) * h[(ax + 2) % 3]
					if PropLib.TYPES[type]["shape"] != "box" and Vector2(at.x, at.z).length() > h.x + 0.001:
						continue
					var q := xf * at
					var out := Vector2(q.x, q.z).length()
					var top := TOP if out < WIDE else (EDGE if out < 1.6 - touching else 0.0)
					most = maxf(most, top - q.y)
	return most


func _run() -> void:
	await frames(3)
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
	for x: float in [0.0, 0.6, 1.0, 1.4]:
		var hit: Dictionary = main._ray(Vector3(x, 2, 0.05), Vector3(x, -1, 0.05), [p])
		var drawn := TOP if x < WIDE else EDGE
		check(not hit.is_empty() and absf(hit["position"].y - drawn) < 0.005, "%.1f m from its middle it is as high as it looks: %.3f m" % [x, hit["position"].y if not hit.is_empty() else -1.0])
	for role: String in ["angel", "demon"]:
		p.unpossess()
		p.set_role(role)
		p.global_position = Vector3(0, 0.02, 3.0)
		p.velocity = Vector3.ZERO
		await frames(5)
		var dir: Vector3 = p.move_basis().inverse() * Vector3.FORWARD
		p.test_input = {"dir": Vector2(dir.x, dir.z)}
		for i in 60:
			await physics_frame
			if p.global_position.z < 0.1:
				break
		p.test_input = {}
		await frames(20)
		check(p.global_position.z < 0.3 and absf(p.global_position.y - TOP) < 0.02, "%s walks up onto it (%.2f m high, %.2f m from its middle)" % [role, p.global_position.y, p.global_position.z])
	p.set_role("demon")
	for type: String in ["med_throne", "furniture/chair_A", "crate", "bench", "barrel", "lamp", "books", "dungeon/plate", "pumpkin", "sport_bicycle", "tool_spade", "hay"]:
		if not PropLib.TYPES.has(type):
			check(false, "no such prop: " + type)
			continue
		# a real one: stood on it, and knocked over
		p.unpossess()
		p.global_position = Vector3(20, 0.02, 0)
		main._spawn_prop(type, Vector3(0, TOP, 0), Vector3(0, 0.5, 0))
		var it: Node3D = main.props[-1]
		await frames(2)
		var tall := PropLib.height(type)
		main.bump(it, Vector3(0.2, 0, 1).normalized() * 2.6 * PropLib.shove_mass(type), null)
		await frames(200)
		var real := deep(type, it.global_transform * Transform3D(Basis(), Vector3(0, tall * 0.5, 0)))
		var on_it := Vector2(it.global_position.x, it.global_position.z).length() < 1.6
		it.free()
		# ...and a player who is one
		p.global_position = Vector3(0, TOP + 0.02, 0)
		p.velocity = Vector3.ZERO
		p.force_possess(type)
		p.global_position = Vector3(0, TOP + 0.02, 0)
		p.visual_root.rotation.y = 0.5
		await frames(20)
		# (a round one stands upright however its look has turned)
		var stood := deep(type, Transform3D(Basis(Vector3.UP, p.shown_yaw()) * (Basis() if PropLib.TYPES[type].get("round", false) else p._tumble), p.solid_shape()[1].origin))
		main.bump(p, Vector3(0.2, 0, 1).normalized() * 2.6 * PropLib.shove_mass(type), null)
		await frames(200)
		var shoved := deep(type, Transform3D(Basis(Vector3.UP, p.shown_yaw()) * (Basis() if PropLib.TYPES[type].get("round", false) else p._tumble), p.solid_shape()[1].origin))
		check(real < 0.02 and stood < 0.02 and shoved < 0.02, "a %s on it: knocked over it lies %.3f m deep at most (%s), a player who is one stands %.3f and lies %.3f m deep" % [type, maxf(real, 0.0), "still on it" if on_it else "off it", maxf(stood, 0.0), maxf(shoved, 0.0)])
	# pushed out over its rim, till the middle is just past it: a real one went straight down there, into the side of the step, while
	# a disguise slid off clear of it
	for type: String in ["med_throne", "furniture/chair_A", "crate", "bench", "barrel", "beach_cooler", "pumpkin", "hay"]:
		var tall := PropLib.height(type)
		var worst := [0.0, 0.0]
		var far := [0.0, 0.0]
		for turn: float in [0.0, 0.6]:
			for past: float in [0.03, 0.15]:
				var h := PropLib.dims(type) * 0.5
				var reach := h.x if PropLib.TYPES[type]["shape"] != "box" else h.x * cos(turn) + h.z * sin(turn)   # (a wide one stands clear of the upper step)
				var at := Vector3(maxf(1.6, 1.22 + reach) + past, EDGE, 0)
				p.unpossess()
				p.global_position = Vector3(20, 0.02, 0)
				main._spawn_prop(type, at, Vector3(0, turn, 0))
				var it: Node3D = main.props[-1]
				await frames(2)
				main.knock_prop(it.get_meta("prop_index"), Vector3(0.02, 0, 0))
				await frames(150)
				worst[0] = maxf(worst[0], deep(type, it.global_transform * Transform3D(Basis(), Vector3(0, tall * 0.5, 0))))
				far[0] = maxf(far[0], it.global_position.x - at.x)
				it.free()
				p.global_position = Vector3(20, 0.02, 0)
				p.velocity = Vector3.ZERO
				p.force_possess(type)
				p.visual_root.rotation.y = turn
				p.global_position = at
				main._shove_disguise(p, Vector3(0.02, 0, 0))
				await frames(150)
				worst[1] = maxf(worst[1], deep(type, Transform3D(Basis(Vector3.UP, p.shown_yaw()) * (Basis() if PropLib.TYPES[type].get("round", false) else p._tumble), p.solid_shape()[1].origin)))
				far[1] = maxf(far[1], p.global_position.x - at.x)
		check(worst[0] < 0.02 and worst[1] < 0.02, "a %s let go just past its rim: a real one ends %.3f m deep in its side, %.2f m further out, a player who is one %.3f and %.2f" % [type, worst[0], far[0], worst[1], far[1]])
	# shoved at it over the floor, harder and harder: a real one went on along the floor, and stopped with its side in the step where a
	# disguise was up on it
	for type: String in ["furniture/chair_A", "crate", "barrel", "beach_cooler", "bench", "pumpkin"]:
		var h := PropLib.dims(type) * 0.5
		var worst := [0.0, 0.0, 0.0]
		var ends := ""
		for v: float in [1.0, 1.5, 2.0, 2.5, 3.0, 3.0 if type == "pumpkin" else 4.0]:   # (a ball at 4 m/s goes right over it; a player who is one bounces off its upper step)
			var at := Vector3(1.6 + h.x + 0.15, 0.0, 0)
			var push := Vector3(-v * PropLib.shove_mass(type), 0, 0)
			p.unpossess()
			p.global_position = Vector3(20, 0.02, 0)
			main._spawn_prop(type, at, Vector3.ZERO)
			var it: Node3D = main.props[-1]
			await frames(2)
			main.knock_prop(it.get_meta("prop_index"), push)
			await frames(200)
			var mid: Vector3 = it.global_transform * Vector3(0, h.y, 0)
			worst[0] = maxf(worst[0], deep(type, Transform3D(it.global_basis, mid), 0.03))
			it.free()
			p.global_position = Vector3(20, 0.02, 0)
			p.velocity = Vector3.ZERO
			p.force_possess(type)
			p.visual_root.rotation.y = 0.0
			p.global_position = at
			main._shove_disguise(p, push)
			await frames(200)
			var ours: Vector3 = p.solid_shape()[1].origin
			worst[1] = maxf(worst[1], deep(type, Transform3D(Basis(Vector3.UP, p.shown_yaw()) * (Basis() if PropLib.TYPES[type].get("round", false) else p._tumble), ours), 0.03))
			worst[2] = maxf(worst[2], absf(ours.y - mid.y))
			ends += " %.2f/%.2f" % [mid.x, ours.x]
		check(worst[0] < 0.02 and worst[1] < 0.02 and worst[2] < 0.03, "a %s shoved at it six times: a real one ends %.3f m deep in it at most, a player who is one %.3f, their heights %.3f m apart at most (x%s)" % [type, worst[0], worst[1], worst[2], ends])
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)
