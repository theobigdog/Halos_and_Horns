# An angel's head goes where the angel looks (head_look.gd), on every body and every screen; the words about it are an angel's only, cleaned by the host.
#   godot --headless --fixed-fps 60 -s res://tests/test_head_look.gd      (-- --all: every angel)
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Remote = preload("res://scripts/remote_player.gd")
const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


# Which way the face is turned from how the same body holds it looking straight ahead: [up, round], in degrees.
func _seen(b, look: Vector2, vel := Vector3.ZERO) -> Array:
	b.look = look
	var sk: Skeleton3D = b._sk
	var i := sk.find_bone("head")
	var out := [null]
	var grab := func() -> void: out[0] = sk.get_bone_global_pose(i).basis.get_rotation_quaternion()   # (as it is drawn: after every modifier)
	sk.skeleton_updated.connect(grab)
	for k in 90:
		b.global_position += vel * DT
		await process_frame
	sk.skeleton_updated.disconnect(grab)
	return out


func _turned(from: Quaternion, to: Quaternion) -> Vector2:
	var f := (to * from.inverse()).normalized() * Vector3.BACK   # (the skeleton faces +Z)
	return Vector2(rad_to_deg(asin(clampf(f.y, -1.0, 1.0))), rad_to_deg(atan2(f.x, f.z)))


func _run() -> void:
	await process_frame
	var who := [["plain", {}]]
	var n := 0
	for t: String in Characters.TALL:
		if load(Characters.TALL[t]).ROLE == "angel":
			n += 1
			if n % 8 == 0 or "--all" in OS.get_cmdline_user_args():
				who.append([t, {"head": t, "upper": t, "lower": t, "crown": Characters.set_crown(t), "skin": "natural", "trail": ""}])
	for w: Array in who:
		var b = Bodies.make("angel", w[1])
		root.add_child(b)
		while b.get("pending") != "":
			await process_frame
		var ahead: Array = await _seen(b, Vector2.ZERO)
		var up := _turned(ahead[0], (await _seen(b, Vector2(0.9, 0.0)))[0])
		var down := _turned(ahead[0], (await _seen(b, Vector2(-0.9, 0.0)))[0])
		var left := _turned(ahead[0], (await _seen(b, Vector2(0.0, 1.0)))[0])
		check(up.x > 32.0 and down.x < -32.0 and absf(up.y) < 12.0 and absf(down.y) < 12.0, "%s looks up (%.0f degrees) and down (%.0f)" % [w[0], up.x, down.x])
		check(left.y > 40.0 and left.y < 70.0, "...and round to the left on a free look (%.0f)" % left.y)
		var far := _turned(ahead[0], (await _seen(b, Vector2(1.55, PI)))[0])
		check(far.x < 62.0 and absf(far.y) < 110.0, "...never further than a neck goes (%.0f up, %.0f round)" % [far.x, far.y])
		var back := _turned(ahead[0], (await _seen(b, Vector2.ZERO))[0])
		check(back.length() < 6.0, "...and straight ahead again")
		b.free()
	var d = Bodies.make("demon", {})
	root.add_child(d)
	check(d._looks == null, "a demon's head tells nobody where they look")
	d.free()

	# the words: through the host, to everybody else
	var net: Node = NetGame.new()
	check(NetGame._clean_look(Vector2(9, -9)).is_equal_approx(Vector2(1.57, -3.14)) and NetGame._clean_look(Vector2(NAN, 0)) == Vector2.ZERO
			and NetGame._clean_look("up") == Vector2.ZERO and NetGame._clean_look(null) == Vector2.ZERO, "junk from a changed game is no look")
	net.free()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	net = NetGame.new()
	net.main = main
	net.is_host = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	net.phase = "hunting"
	var pos := Vector3(3, 0, 3)
	for p: Array in [[2, "angel"], [3, "demon"], [4, "demon"]]:
		net.peers[p[0]] = {"eid": p[0] * 10, "in_round": true, "pos": pos, "yaw": 0.3, "form": "barrel" if p[0] == 4 else "", "role": p[1], "look": Vector2(0.5, 0.2)}
	var rows: Array = net._states_for(3) + net._states_for(2)
	var told := rows.filter(func(r): return r[4] == "angel").map(func(r): return r[8])
	var hidden := rows.filter(func(r): return r[4] == "demon").map(func(r): return r[8])
	check(told == [Vector2(0.5, 0.2)], "a demon's game is told where an angel looks %s" % [told])
	check(hidden.size() == 3 and hidden.all(func(v): return v == null), "...and nobody where a demon does %s" % [hidden])
	net.is_host = false
	net.my_eid = 30
	net.s_states([[20, pos, 0.3, "", "angel", "", false, false, Vector2(0.5, 0.2), 1.0], [40, pos + Vector3(4, 0, 0), 0.0, "barrel", "demon", "", false, false, null, 1.0]])
	var r = net.remotes.get(20)
	check(r != null and (r._visual.look as Vector2).is_equal_approx(Vector2(0.5, 0.2)), "...and draws it so")
	net.queue_free()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
