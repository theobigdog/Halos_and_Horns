# Righteous Chains (righteous_chains.gd): where they come up, whom they hold and how long, what can be told from them (nothing of a demon), and the host:
# nobody runs or flies out of them, and an honest demon on a good line or a bad one is never put back.
#   godot --headless --fixed-fps 60 -s res://tests/test_chains.gd
extends "res://tests/test_cheaters.gd"

const SlowGround = preload("res://scripts/slow_ground.gd")
const Chains = preload("res://scripts/righteous_chains.gd")
const HERE := Vector3(0, 0, 0)


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 70, "ceiling": 60, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	await _theirs()
	await _where()
	await _ours()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func grow(at: Vector3, old := 1.0) -> Node3D:
	var f := Chains.new()
	f.radius = Skills.chains_radius()
	f.life_time = Skills.chains_time()
	f.position = at
	main.add_child(f)
	f.age = old
	return f


func _theirs() -> void:
	var f := grow(HERE, 0.0)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	check(SlowGround.takes(space, "demon", HERE) == 0.0, "the ground glows first: nobody is held yet")
	f.age = Chains.WARN + 0.1
	check(SlowGround.takes(space, "demon", HERE) == Skills.chains_slow() and SlowGround.takes(space, "angel", HERE) == 0.0, "then demons are, angels never")
	var r := Skills.chains_radius()
	check(SlowGround.takes(space, "demon", HERE + Vector3(r - 0.1, 0, 0)) > 0.0 and SlowGround.takes(space, "demon", HERE + Vector3(r + 0.1, 0, 0)) == 0.0, "as far as they reach (%.1f m)" % r)
	check(SlowGround.chained("demon", HERE + Vector3.UP * 1.3) and not SlowGround.chained("demon", HERE + Vector3.UP * 2.5), "jumping doesn't get you out; on a roof you are out of it")
	f.age = Chains.WARN + Skills.chains_time() + 0.1
	check(SlowGround.takes(space, "demon", HERE) == 0.0, "after %.0f s they let go" % Skills.chains_time())
	f.free()
	check(SlowGround.fields.is_empty(), "...and are forgotten")
	# nothing of it depends on who is there
	var looks := []
	for demon_there in [false, true]:
		var b: Node3D = null
		if demon_there:
			b = block(HERE + Vector3(1.0, 0.4, 0.3), Vector3(0.6, 0.8, 0.6))   # (solid like somebody disguised, on no layer the chains feel for)
			b.collision_layer = 2
			await physics_frame
			await physics_frame
		var g := grow(HERE)
		var mm: MultiMesh = g.find_children("*", "MultiMeshInstance3D", true, false)[0].multimesh
		looks.append(range(mm.instance_count).map(func(i): return [mm.get_instance_transform(i), mm.get_instance_custom_data(i)]))
		g.free()
		if b != null:
			b.free()
	check(looks[0] == looks[1] and looks[0].size() > 10, "they stand just the same with a demon among them (%d chains)" % looks[0].size())


func _where() -> void:
	main.role = "angel"
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.global_position = Vector3(0, 0.1, 20)
	await physics_frame
	var eye := p.global_position + Vector3.UP * 1.4
	var made := func(dir: Vector3) -> Vector3:
		main.authority_skill(p, 0, "chains", eye, dir, Vector3.ZERO, -1)
		var f: Node3D = SlowGround.fields[-1]
		var at := f.global_position
		f.free()
		return at
	var down: Vector3 = made.call(Vector3(0, -1.4, -8).normalized())
	check(down.distance_to(Vector3(0, 0, 12)) < 0.9, "they come up where the crosshair points (%s)" % down)
	var far: Vector3 = made.call(Vector3(0, 0, -1))
	check(absf(far.z - (20 - Skills.chains_reach())) < 0.5 and absf(far.y) < 0.1, "...no further than they reach, and on the ground (%s)" % far)
	var wall := block(Vector3(0, 2, 14), Vector3(8, 4, 0.4))
	await physics_frame
	await physics_frame
	var near: Vector3 = made.call(Vector3(0, 0, -1))
	check(near.z > 14.2 and absf(near.y) < 0.1, "...and on this side of a wall (%s)" % near)
	wall.free()


func _ours() -> void:
	main.role = "demon"
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.loadout["demon"] = ["fly", "possess"]
	for form: String in ["", "furniture/lamp_standing"]:
		var went := []
		for on in [false, true]:
			p.global_position = Vector3(0, 0.1, 3.0)
			p.velocity = Vector3.ZERO
			if form != "":
				p.become_possessed(form, p.global_position, 0.0, -1)
			for i in 5:
				await physics_frame
			var f: Node3D = grow(HERE) if on else null
			p.test_input = {"dir": Vector2(0, -1), "run": true}
			for i in 45:
				await physics_frame
			var z := p.global_position.z
			for i in 20:
				await physics_frame
			went.append((z - p.global_position.z) * 3.0)
			p.test_input = {}
			if f != null:
				f.free()
		check(absf(went[1] / went[0] - (1.0 - Skills.chains_slow())) < 0.05, "%s: %.1f m/s in them, %.1f without" % ["a demon" if form == "" else "a demon as a prop", went[1], went[0]])
	main.start_practice()
	p.loadout["demon"] = ["fly", "possess"]
	p.global_position = HERE + Vector3.UP * 0.1
	p.hatred = 100.0
	var f := grow(HERE)
	p.test_input = {"fly": true}
	for i in 60:
		await physics_frame
	check(not p.flying and p.global_position.y < 0.3, "nobody flies off out of them")
	check(main._in_chains, "...and is told why")
	f.free()
	for i in 30:
		await physics_frame
	check(p.flying and p.global_position.y > 0.5, "...till they are gone")
	p.test_input = {}


func _hosted() -> void:
	net = Host.new()
	net.main = main
	net.is_host = true
	net.touch_wait = 0.0
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	main.net = net
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	await physics_frame
	var fast: float = net.run_speed("demon", "")
	var share := 1.0 - Skills.chains_slow()
	var f := grow(HERE)
	f.set_process(false)   # (its own clock: the host's is the test's)
	for form: String in ["", "furniture/lamp_standing"]:
		for every: float in [1.0 / RATE, 0.25]:
			table(1, {2: "demon"})
			net.peers[2]["form"] = form
			var at := Vector3(0, 0.1, 3.0)
			stand(2, at)
			var run: float = net.run_speed("demon", form)
			var t := 0.0
			while t < 2.4:   # (they come up under it: it hears so 0.2 s later)
				at.z -= run * (share if t > 0.2 else 1.0) * every
				say(at, form, every)
				t += every
			check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "held%s, %.2f s between words: nothing to say %s" % [" as a prop" if form != "" else "", every, net.cheat_log])
	table(1, {2: "demon"})
	stand(2, Vector3(0, 0.1, 3.0))
	var far := 0.0
	for i in int(6.0 * RATE):
		var was: Vector3 = net.peers[2]["valid_pos"]
		say(was + Vector3(0, 0, -fast / RATE * (1.0 if int(i / RATE / 0.5) % 2 == 0 else -1.0)))
		far += was.distance_to(net.peers[2]["valid_pos"])
	check(far < fast * 6.0 * 0.75 and got("moving too fast"), "a game that doesn't slow down gets %.0f m in 6 s, not %.0f" % [far, fast * 6.0])
	net._skill_allowed(2, "chains", Vector3.ZERO)
	table(1, {2: "angel"})
	net.peers[2]["loadout"]["angel"] = ["chains", "kick"]
	stand(2, HERE)
	check(net._skill_allowed(2, "chains", HERE + Vector3.UP * 1.4) and not net._skill_allowed(2, "chains", HERE + Vector3.UP * 1.4), "one at a time")
	f.free()
	net.queue_free()
