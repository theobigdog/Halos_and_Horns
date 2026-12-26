# Held fast between two solid things out in the open (Dec 22: angels wedged between two stones of the ash island for the rest
# of the round, where no key, dash or leap moved them): whoever is wedged and pushes to get out is moved out, to a spot their
# own body could have got to; and nobody else is: sitting still, one short push, running at a wall, behind a teammate, riding.
#   godot --headless --fixed-fps 60 -s res://tests/test_wedged.gd
# (Online, where the host does it for everybody: tests/test_wedged_net.sh)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")

const SLOT := Vector3(0, 0, -8)          # two high blocks 68 cm apart (an angel is 70 wide; an edge within reach it would climb)
const BY_WALL := Vector3(-14.0, 0, 4)     # the same, one of them a long high wall (its far side is x < -14.8)
const IN_ROOM := Vector3(14, 0, 4)       # ...and in a closed room, 4 m square
const CRATE := Vector3(0, 0, 10)         # a slot a crate is 2 cm too wide for
const DEAD_END := Vector3(12, 0, -10)    # a passage 0.9 m wide, shut at the back (-z)

var main: Node
var unstick: GDScript = load("res://scripts/unstick.gd")   # (called by name: the checks of what happens in play run without its new parts too)
var failures := 0


func _initialize() -> void:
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


static func block(at: Vector3, size: Vector3) -> Dictionary:
	return {"type": "block", "pos": [at.x, at.y + size.y * 0.5, at.z], "size": [size.x, size.y, size.z], "color": "#888888"}


static func slot(at: Vector3, wide: float, long := 1.2, high := 4.0) -> Array:
	return [block(at + Vector3(wide * 0.5 + 0.4, 0, 0), Vector3(0.8, high, long)), block(at - Vector3(wide * 0.5 + 0.4, 0, 0), Vector3(0.8, high, long))]


# Puts the player there, at rest. Where they are once they have settled.
func put(at: Vector3) -> Vector3:
	var p = main.player
	p.test_input = {"dir": Vector2.ZERO}
	p.global_position = at
	p.velocity = Vector3.ZERO
	p._struggled = 0.0
	p._struggle_rest = 0.0
	await frames(20)
	return p.global_position


# Pushes for `secs`, a new way every half second (`one_way`: only that way), a hop now and then. [seconds till they were somewhere else (over
# 0.5 m off; -1: never), the furthest they went in one step]
func push(secs: float, one_way := INF, hop := true) -> Array:
	var p = main.player
	var from: Vector3 = p.global_position
	var out := -1.0
	var leap := 0.0
	for f in int(secs * 60.0):
		p.rotation.y = one_way if one_way < INF else floorf(f / 30.0) * 2.4
		p.sprint_stamina = 100.0
		p.test_input = {"dir": Vector2(0, -1), "run": f % 120 < 60, "jump": hop and f % 40 < 3}
		var was: Vector3 = p.global_position
		await physics_frame
		leap = maxf(leap, p.global_position.distance_to(was))
		if out < 0.0 and p.global_position.distance_to(from) > 0.5:
			out = f / 60.0
			if one_way == INF:
				break
	p.test_input = {"dir": Vector2.ZERO}
	return [out, leap]


func as_role(role: String) -> void:
	main.role = role
	main.start_practice()
	await frames(5)
	if main.state == main.State.HIDING:   # (an angel's hunt is on already)
		main.time_left = 0.0
	await frames(5)
	main.time_left = 99999.0
	main.player.frozen = false
	main.player.loadout = {"angel": ["dash", "leap"], "demon": ["fly", "possess"]}
	for q in main.demon_targets():
		q.queue_free()
	await frames(3)


func _run() -> void:
	while main.world_root == null or main.player == null or not main._settings_loaded:
		await process_frame
	await frames(5)
	var crate: Vector3 = PropLib.dims("crate")
	var pieces := [{"type": "angel_spawn", "pos": [0, 0.1, 18]}, {"type": "demon_spawn", "pos": [5, 0.1, 18]}]
	pieces += slot(SLOT, 0.68) + slot(CRATE, crate.x - 0.02, 1.4)
	pieces += [block(BY_WALL - Vector3(0.34 + 0.25, 0, 0), Vector3(0.5, 5, 16)), block(BY_WALL + Vector3(0.34 + 0.4, 0, 0), Vector3(0.8, 4, 1.2)),
			block(BY_WALL + Vector3(0.34 + 0.06 + 0.4, 1.9, -5), Vector3(0.8, 3, 1.2))]
	pieces += slot(IN_ROOM, 0.68, 0.8, 1.8)
	for w: Array in [[Vector3(2.25, 0, 0), Vector3(0.5, 3, 5)], [Vector3(-2.25, 0, 0), Vector3(0.5, 3, 5)], [Vector3(0, 0, 2.25), Vector3(5, 3, 0.5)], [Vector3(0, 0, -2.25), Vector3(5, 3, 0.5)], [Vector3(0, 3, 0), Vector3(5, 0.4, 5)]]:
		pieces.append(block(IN_ROOM + w[0], w[1]))
	pieces += slot(DEAD_END, 0.9, 3.0, 3.0) + [block(DEAD_END - Vector3(0, 0, 1.75), Vector3(3, 3, 0.5))]
	pieces.append({"type": "building", "kind": "carousel", "pos": [-13, 0, -14]})
	main.load_map(MapData.clean({"size": 28, "random_props": 0, "pieces": pieces}))
	await as_role("angel")
	await _wedged()
	await _left_alone()
	await _disguised()
	_no_way_through()
	await _edge()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


func _wedged() -> void:
	var p = main.player
	for spot: Array in [[SLOT, "between two blocks"], [BY_WALL, "between a block and a long wall"]]:
		var at: Vector3 = await put(spot[0] + Vector3.UP * 0.02)
		var got := await push(12.0)
		var to: Vector3 = p.global_position
		check(at.distance_to(spot[0]) < 0.1 and got[0] > 4.0 and got[0] < 9.0, "wedged %s and pushing: moved out after about 6 s (%.1f s, to %s)" % [spot[1], got[0], to.snapped(Vector3.ONE * 0.1)])
		await frames(30)
		var from: Vector3 = p.global_position
		var free := await push(2.0)
		check(from.distance_to(spot[0]) < 6.0 and free[0] >= 0.0 and free[0] < 1.5, "...to somewhere near they can walk off from")
		check(from.x > -14.5, "...on this side of the wall")
	# between a wall and a fridge (a block over it, or they would climb it): a real one and a demon posing as one, both alike
	const FRIDGE := "restaurant/fridge_A"
	for how in ["a fridge", "a demon disguised as a fridge"]:
		var at: Vector3 = BY_WALL + Vector3(0, 0, -5)
		var by: Vector3 = at + Vector3(0.34 + PropLib.dims(FRIDGE).x * 0.5, 0, 0)
		var thing: Node3D
		if how == "a fridge":
			main._spawn_prop(FRIDGE, by, Vector3.ZERO)
			thing = main.props[-1]
		else:
			thing = RemotePlayer.new()
			root.add_child(thing)
			thing.apply_state(by, 0.0, FRIDGE, "demon")
			thing.set_process(false)
			thing.global_position = by
		at = await put(at + Vector3.UP * 0.02)
		var out := await push(12.0, INF, false)
		check(out[0] > 4.0 and out[0] < 9.0, "wedged between a wall and %s: moved out after about 6 s (%.1f s, from %s to %s)" % [how, out[0], at.snapped(Vector3.ONE * 0.01), p.global_position.snapped(Vector3.ONE * 0.01)])
		main.props.erase(thing)
		thing.free()
		await frames(2)
	await put(IN_ROOM + Vector3.UP * 0.02)
	var got := await push(12.0)
	check(got[0] > 4.0 and p.global_position.distance_to(main.rescue_spot("angel")) < 1.5, "wedged in a closed room: back at the start, not just outside its wall (%s)" % p.global_position.snapped(Vector3.ONE * 0.1))


func _left_alone() -> void:
	var p = main.player
	var at := await put(SLOT + Vector3.UP * 0.02)
	await frames(720)
	check(p.global_position.distance_to(at) < 0.1, "wedged and not touching a key for 12 s: left alone")
	at = await put(SLOT + Vector3.UP * 0.02)
	var short := await push(2.5)
	await frames(660)
	check(short[0] < 0.0 and p.global_position.distance_to(at) < 0.1, "a push of 2.5 s and then 11 s of sitting still: left alone")
	at = await put(Vector3(-14.0, 0.05, 9.0))
	var run := await push(12.0, PI * 0.5, false)
	check(run[1] < 0.3 and p.global_position.distance_to(at) < 1.5, "running at a wall for 12 s: left alone (%.2f m in one step at most)" % run[1])
	# in a dead end, a teammate (the host's copy of a joined one, and one of our own kind) close behind: they will move on
	for how in ["a joined teammate", "somebody"]:
		var mate: Node3D
		if how == "somebody":
			mate = CharacterBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = load("res://scripts/bodies.gd").make_shape("angel")
			cs.position.y = 0.85
			mate.add_child(cs)
			root.add_child(mate)
			mate.global_position = DEAD_END + Vector3(0, 0.02, -0.45)
		else:
			mate = RemotePlayer.new()
			root.add_child(mate)
			mate.apply_state(DEAD_END + Vector3(0, 0.02, -0.45), 0.0, "", "angel")
			mate.set_process(false)
		at = await put(DEAD_END + Vector3(0, 0.02, -1.14))
		var got := await push(12.0, INF, false)
		check(got[0] < 0.0, "shut in a dead end by %s for 12 s: left where they are (%s)" % [how, p.global_position.snapped(Vector3.ONE * 0.01)])
		mate.free()
		await frames(2)
	# on a turning carousel, sitting still and pushing at whatever is there
	at = await put(Vector3(-13, 1.2, -14) + Vector3(1.9, 0, 0))
	main.center_label.text = ""
	var told := false
	var turned := 0.0
	for f in 840:
		p.test_input = {"dir": Vector2.ZERO} if f < 240 else {"dir": Vector2(0, -1)}
		p.rotation.y = f * 0.01
		var was: Vector3 = p.global_position
		await physics_frame
		told = told or main.center_label.text.begins_with("You were stuck")
		turned += p.global_position.distance_to(was)
	p.test_input = {"dir": Vector2.ZERO}
	check(not told and turned > 3.0, "14 s on a carousel, going round and pushing about: never moved off it by us (%.1f m round)" % turned)


func _disguised() -> void:
	await as_role("demon")
	var p = main.player
	p.force_possess("crate")
	await frames(3)
	var at := await put(CRATE + Vector3.UP * 0.02)
	p.rotation.y = 0.0
	await frames(720)
	check(p.global_position.distance_to(at) < 0.15, "a demon sitting in a slot too tight for its crate, for 12 s: left alone")
	at = await put(CRATE + Vector3.UP * 0.02)
	p.test_input = {"dir": Vector2(0, -1)}
	p.rotation.y = 0.0
	await frames(90)
	p.test_input = {"dir": Vector2.ZERO}
	var there: Vector3 = p.global_position
	await frames(660)
	check(p.global_position.distance_to(there) < 0.1, "...and after one nudge at it")
	p.unpossess()


# `pull_free` itself, from all along a wall and all round the closed room: never to the other side.
func _no_way_through() -> void:
	var has: bool = unstick.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "pull_free")
	check(has, "there is a way out for the wedged (Unstick.pull_free)")
	if not has:
		return
	var world: World3D = main.get_world_3d()
	var skip := [main.player.get_rid()]
	var through := 0
	var none := 0
	var tried := 0
	var t0 := Time.get_ticks_usec()
	for role in ["angel", "demon"]:
		var cap: CapsuleShape3D = load("res://scripts/bodies.gd").make_shape(role)
		var rel := Transform3D(Basis(), Vector3.UP * cap.height * 0.5)
		for i in 60:
			# against this side of the long wall, 1 cm into it, from its foot to near its top
			var feet := Vector3(-14.34 + cap.radius - 0.01, 0.02 + (i % 4) * 0.9, -3.5 + i * 0.25)
			var to = unstick.pull_free(world, cap, rel, feet, skip, main.EDGE)
			tried += 1
			none += 1 if to == null else 0
			through += 1 if to != null and to.x < -14.3 else 0
			# and in the closed room, by each wall
			var a := i * TAU / 60.0
			var d := Vector3(cos(a), 0, sin(a))
			var r := (2.0 - cap.radius + 0.01) / maxf(absf(d.x), absf(d.z))
			to = unstick.pull_free(world, cap, rel, IN_ROOM + d * r + Vector3.UP * 0.02, skip, main.EDGE)
			tried += 1
			through += 1 if to != null else 0
	print("[wedged] %.1f ms a look for a way out" % ((Time.get_ticks_usec() - t0) / 1000.0 / tried))
	check(through == 0 and none < 30, "asked for a way out %d times beside a wall and in a closed room: through the wall %d times (%d by the wall had none)" % [tried, through, none])


# Being moved out never puts anybody past a bent wall (the ash island: the floor goes on beyond it).
func _edge() -> void:
	main.load_map(MapData.load_file("res://maps/ash_island.json"), "res://maps/ash_island.json")
	await as_role("angel")
	var world: World3D = main.get_world_3d()
	var cap: CapsuleShape3D = load("res://scripts/bodies.gd").make_shape("angel")
	var rel := Transform3D(Basis(), Vector3.UP * cap.height * 0.5)
	var knows: bool = unstick.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "way_out" and m["args"].size() > 5)
	var past := [0, 0]
	var spots := 0
	for i in 240:
		var d := Vector2.from_angle(TAU * i / 240.0)
		for back: float in [0.2, 1.2]:
			var q: Vector2 = main.EDGE.pull_in(d * 60.0, back)
			spots += 1
			for k in 2:
				var to = unstick.callv("way_out", [world.direct_space_state, cap, rel, Vector3(q.x, 0.05, q.y), [main.player.get_rid()]] + ([main.EDGE] if k == 1 and knows else []))
				past[k] += 1 if to != null and not main.EDGE.within(to.x, to.z) else 0
	check(past[1] == 0, "moved out of something by the island's wall, at %d spots: past it %d times (%d if the edge isn't asked)" % [spots, past[1], past[0]])
