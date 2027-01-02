# Cloud steps hold angels and nobody else, ember vents throw demons as themselves and nobody else (cloud_step.gd, sky_pieces.gd): with the real player in
# practice, and as the host sees what honest and cheating guests say of it.
#   godot --headless --fixed-fps 60 -s res://tests/test_cloud_step.gd [-- --only=pieces,clouds,vents,props,host,creative]
extends "res://tests/test_cheaters.gd"

const CloudStep = preload("res://scripts/cloud_step.gd")
const Arrivals = preload("res://scripts/arrivals.gd")
const HB = preload("res://scripts/hollow_buildings.gd")

const CLOUD := Vector3(0, 2.0, 0)        # its flat lies at 2.8
const TOP := 2.8
const LOW := Vector3(0, 1.1, -20)        # at 1.9: over anybody's jump, in reach of an angel's hands
const VENT := Vector3(20, 0, 0)
const LADEN := Vector3(-20, 3.0, 0)      # somebody put props on this one
const GRATE := 0.12
const PARTS := ["pieces", "clouds", "vents", "props", "host", "creative"]


func _map() -> Dictionary:
	return MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": [
		{"type": "building", "kind": "cloud_step", "pos": [CLOUD.x, CLOUD.y, CLOUD.z]},
		{"type": "building", "kind": "cloud_step", "look": 1, "pos": [LOW.x, LOW.y, LOW.z]},
		{"type": "building", "kind": "cloud_step", "pos": [LADEN.x, LADEN.y, LADEN.z], "size": [1.5, 1, 1.5]},
		{"type": "building", "kind": "ember_vent", "pos": [VENT.x, VENT.y, VENT.z]},
		{"type": "prop", "prop": "crate", "pos": [LADEN.x - 0.9, LADEN.y + 0.8, LADEN.z]},
		{"type": "prop", "prop": "barrel", "pos": [LADEN.x + 0.9, LADEN.y + 0.8, LADEN.z]},
		{"type": "prop", "prop": "crate", "pos": [VENT.x, GRATE, VENT.z + 12.0]},
		{"type": "prop", "prop": "crate", "fixed": true, "pos": [LADEN.x, LADEN.y + 0.8, LADEN.z + 1.0]},
		{"type": "prop", "prop": "crate", "fixed": true, "pos": [-10, 3.0, 10]}]})


func _run() -> void:
	for i in 5:
		await physics_frame
	Arrivals.off = true
	var only := PackedStringArray(PARTS)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	main.load_map(_map())
	await steps(5)
	for part: String in PARTS:
		if part in only:
			await call("_" + part)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func steps(n: int) -> void:
	for i in n:
		await physics_frame


# A round of practice as one of them, standing at `at`.
func as_one(role: String, at: Vector3, form := "") -> CharacterBody3D:
	main.role = role
	main.start_practice()
	await steps(3)
	var p: CharacterBody3D = main.player
	p.test_input = {"dir": Vector2.ZERO}
	put(p, at)
	if form != "":
		p.become_possessed(form, at, 0.0, -1)
		put(p, at)
	return p


func put(p: Node3D, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO


# How high they get in the next `n` steps, and where they are then.
func rise(p: Node3D, n := 90) -> float:
	var top := p.global_position.y
	for i in n:
		await physics_frame
		top = maxf(top, p.global_position.y)
	return top


func _pieces() -> void:
	check(CloudStep.vents == [VENT], "the map's one vent is known (%s)" % [CloudStep.vents])
	for look in 2:
		var c: Node3D = HB.make("cloud_step", look)
		var bodies := c.find_children("*", "CollisionObject3D", true, false)
		check(bodies.size() == 1 and bodies[0].collision_layer == CloudStep.LAYER and bodies[0].collision_mask == 0, "a cloud step (look %d) is solid on its own layer only" % look)
		c.free()
	var v: Node3D = HB.make("ember_vent")
	var solid := v.find_children("*", "CollisionObject3D", true, false)
	check(solid.size() == 1 and solid[0].collision_layer == 1, "an ember vent is solid for everybody")
	check(v.find_children("*", "Area3D", true, false).is_empty() and v.find_children("*", "AnimationPlayer", true, false).is_empty() and v.get_script() == null, "...and has nothing that could answer to who stands on it")
	v.free()
	check(HB.scalable("cloud_step") and not HB.scalable("ember_vent"), "a cloud step comes in any size, a vent in one")
	var big: Dictionary = MapData.clean({"size": 20, "pieces": [{"type": "building", "kind": "ember_vent", "pos": [0, 0, 0], "size": [3, 3, 3]}]})
	check(not big["pieces"][0].has("size"), "...whatever a map says")


func _clouds() -> void:
	var p := await as_one("angel", CLOUD + Vector3(0, 2.5, 0))
	await steps(90)
	check(p.is_on_floor() and absf(p.global_position.y - TOP) < 0.06, "an angel lands on a cloud step (%.2f)" % p.global_position.y)
	p.test_input = {"dir": Vector2.ZERO, "jump": true}
	var top := await rise(p, 30)
	p.test_input = {"dir": Vector2.ZERO}
	await steps(60)
	check(top > TOP + 0.6 and absf(p.global_position.y - TOP) < 0.06, "...jumps off it and lands on it again (%.2f up)" % (top - TOP))
	put(p, LOW + Vector3(0, -LOW.y + 0.05, 3.2))
	p.rotation.y = 0.0
	p.test_input = {"dir": Vector2(0, -1), "run": true}
	await steps(8)
	p.test_input = {"dir": Vector2(0, -1), "run": true, "jump": true, "jump_held": true}
	var on := false
	for i in 120:
		await physics_frame
		if p.is_on_floor() and absf(p.global_position.y - (LOW.y + 0.8)) < 0.08:
			on = true
			break
	check(on, "...and pulls itself up onto one over its jump (%.2v)" % p.global_position)
	for who: Array in [["a demon", ""], ["a small disguise", "apple"], ["a crate", "crate"], ["a big disguise", "furniture/couch"]]:
		p = await as_one("demon", CLOUD + Vector3(0, 2.5, 0), who[1])
		check(p.possessed_type == who[1], "(%s it is)" % who[0])
		await steps(120)
		check(p.is_on_floor() and p.global_position.y < 0.3, "%s falls through it (%.2f)" % [who[0], p.global_position.y])
		p.test_input = {"dir": Vector2(1, 0), "run": true}
		var from := p.global_position.x
		await steps(30)
		check(absf(p.global_position.x - from) > 1.0, "...and walks about under it")
	p = await as_one("demon", CLOUD + Vector3(0, 2.5, 0))
	p.guise_left = 20.0
	await steps(120)
	check(p.is_on_floor() and p.global_position.y < 0.3, "a demon in an angel's skin falls through it too (%.2f)" % p.global_position.y)
	# caught on the way through
	for deep: float in [0.35, 0.75, -0.7]:
		p = await as_one("demon", CLOUD + Vector3(0, deep, 0))
		p.set_role("angel")
		await steps(60)
		check(p.is_on_floor() and absf(p.global_position.y - TOP) < 0.08, "who becomes an angel with their feet %.2f m over its foot comes out on top (%.2f)" % [deep, p.global_position.y])
	p = await as_one("demon", CLOUD + Vector3(0, -1.0, 0))
	p.set_role("angel")
	await steps(60)
	check(p.is_on_floor() and p.global_position.y < 0.3, "...one with no more than their head in it drops out of it below (%.2f)" % p.global_position.y)
	p = await as_one("demon", CLOUD + Vector3(0, -2.0, 0))
	p.set_role("angel")
	await steps(60)
	check(p.global_position.y < 0.3, "...one standing under it stays down there")
	# back in the next round
	p = await as_one("angel", CLOUD + Vector3(0, 2.5, 0))
	p.set_role("demon")
	await steps(120)
	check(p.global_position.y < 0.3, "an angel that becomes a demon falls through it again")
	for e: Array in [["a minion that looks like a demon", -1], ["one that looks like a crate", PropLib.type_names().find("crate")]]:
		p = await as_one("demon", Vector3(10, 0.1, 10))
		main._spawn_my_minion(CLOUD + Vector3(0, 1.5, 0), e[1])
		await steps(1)
		var m: Node3D = _minion()
		if m == null:
			check(false, "(no minion)")
			continue
		put(m, CLOUD + Vector3(0, 1.5, 0))
		await steps(120)
		check(is_instance_valid(m) and m.global_position.y < 0.3, "%s falls through it" % e[0])


func _vents() -> void:
	var p := await as_one("angel", VENT + Vector3(0, 0.4, 0))
	var top := await rise(p)
	check(top < 0.6 and p.global_position.y < 0.2, "an angel on a vent stays where it is (%.2f)" % top)
	p = await as_one("demon", VENT + Vector3(0, 0.4, 0))
	top = await rise(p)
	check(top > 10.0 and top < 16.0, "a demon is thrown up (%.1f m)" % top)
	p = await as_one("demon", VENT + Vector3(-3.0, 0.1, 0))
	p.rotation.y = 0.0
	p.test_input = {"dir": Vector2(1, 0), "run": true}
	top = await rise(p, 80)
	check(top > 10.0, "...one that runs onto it as well (%.1f m)" % top)
	p = await as_one("demon", VENT + Vector3(0, 0.4, 0))
	p.guise_left = 20.0
	top = await rise(p)
	check(top > 10.0, "...in an angel's skin too: it is a demon's own body (%.1f m)" % top)
	for form: String in ["apple", "crate", "furniture/couch"]:
		p = await as_one("demon", VENT + Vector3(0, GRATE + 0.05, 0), form)
		top = await rise(p)
		check(top < GRATE + 0.35, "a demon disguised as %s stays on it, as the real one does (%.2f)" % [form, top])
	p.unpossess()
	top = await rise(p)
	check(p.possessed_type == "" and top > 10.0, "...and goes up as soon as it shows itself (%.1f m)" % top)
	for e: Array in [["a minion that looks like a demon", -1, true], ["one that looks like a crate", PropLib.type_names().find("crate"), false]]:
		p = await as_one("demon", Vector3(10, 0.1, 10))
		main._spawn_my_minion(VENT + Vector3(0, 0.3, 0), e[1])
		await steps(1)
		var m: Node3D = _minion()
		if m == null:
			check(false, "(no minion)")
			continue
		put(m, VENT + Vector3(0, 0.3, 0))
		top = await rise(m)
		check((top > 10.0) == e[2], "%s %s (%.1f m)" % [e[0], "is thrown too" if e[2] else "stays", top])


func _props() -> void:
	await as_one("demon", Vector3(10, 0.1, 10))
	await steps(240)
	check(main.PropLib.is_fixed(main.PLACED_PROPS[4][0]) and main.props[4].global_position.y > 2.9, "a crate fixed in the air stays there, as ever")
	for i: int in [0, 1, 3]:
		var q: Node3D = main.props[i]
		check(q.global_position.y < 0.6, "the %s somebody built onto a cloud comes down as the round begins (%.2f)" % [q.get_meta("prop_type"), q.global_position.y])
	var on: Node3D = main.props[2]
	on.global_position = VENT + Vector3(0, GRATE, 0)
	await steps(90)
	check(absf(on.global_position.y - GRATE) < 0.1, "a real crate stays on a vent (%.2f)" % on.global_position.y)


# What the host makes of it. An honest game says where its player really is; a cheating one says what it likes.
func _host() -> void:
	net = Host.new()
	net.main = main
	net.is_host = true
	net.touch_wait = 0.0
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	var on := CLOUD + Vector3(0, 0.81, 0)
	table(1)
	stand(2, on)
	for i in int(20 * RATE):
		say(on + Vector3(sin(i * 0.05) * 0.8, 0, 0))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].y > TOP - 0.1, "host: an angel may stand on a cloud step (%s)" % [net.cheat_log])
	# up onto it from the ground, an honest jump and pull (as high as an angel gets)
	table(1)
	stand(2, LOW + Vector3(0, -LOW.y, 2.2))
	for i in 45:
		var t := (i + 1) / RATE
		var y := minf(t / 0.9, 1.0) * 1.91
		say(LOW + Vector3(0, -LOW.y + y, 2.2 - (clampf(t - 0.9, 0.0, 0.4) / 0.4) * 1.6))
	for i in 90:
		say(LOW + Vector3(0, 0.81, 0.6))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].y > 1.8, "...may climb onto one (%s)" % [net.cheat_log])
	# up through one
	table(1)
	stand(2, CLOUD + Vector3(0, -2.0, 0))
	for i in 30:
		say(CLOUD + Vector3(0, -2.0 + minf(i * 0.16, 1.15), 0))
	say(CLOUD + Vector3(0, 0.82, 0))
	check(net.peers[2]["valid_pos"].y < TOP - 0.3, "...but not rise through one from below (%.2f)" % net.peers[2]["valid_pos"].y)
	for form: String in ["", "crate", "apple"]:
		var who := "a demon" if form == "" else "a demon as %s" % form
		table(1, {2: "demon"})
		net.any_copy = true
		net.peers[2]["form"] = form
		stand(2, Vector3(6, 0, 6))
		net._place(net.peers[2], on)
		net.clock += 3.0
		for i in int(12 * RATE):
			say(on, form)
		check(got("floating"), "host: %s that says it stands on one is floating (%s)" % [who, net.cheat_log.slice(0, 1)])
		# honestly falling through it
		table(1, {2: "demon"})
		net.any_copy = true
		net.peers[2]["form"] = form
		stand(2, Vector3(0, 0, 0))
		net._place(net.peers[2], CLOUD + Vector3(0, 2.0, 0))
		net.clock += 0.2
		var g: float = net._gravity()
		for i in 60:
			var t := (i + 1) / RATE
			say(Vector3(0, maxf(CLOUD.y + 2.0 - 0.5 * g * t * t, 0.0), 0), form)
		check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].y < 0.1, "...one that falls through it is not (%s)" % [net.cheat_log])
	# the vent. (What the host lets anybody get away with on open ground, 6 m for most and a leap for an angel, it does here too: no more than that)
	for e: Array in [["a demon", "demon", "", true], ["a demon disguised as a crate", "demon", "crate", false], ["an angel", "angel", "", false]]:
		var high := _says_thrown(e[1], e[2], VENT + Vector3(0, GRATE, 0))
		if e[3]:
			check(net.cheat_log.is_empty() and high > 9.0, "host: %s may be thrown up by a vent (%.1f m, %s)" % [e[0], high, net.cheat_log])
		else:
			check(not net._vents_take(net.peers[2]), "host: a vent does not take %s" % e[0])
			var else_where := _says_thrown(e[1], e[2], Vector3(20, 0, 20))
			check(high < else_where + 2.0, "...so it gets no higher over one than over open ground (%.1f m, %.1f m)" % [high, else_where])
	# a demon that turns into something on the way, over open ground
	table(1, {2: "demon"})
	net.any_copy = true
	stand(2, VENT + Vector3(0, GRATE, 0))
	var g: float = net._gravity()
	for i in int(3.0 * RATE):
		var t := (i + 1) / RATE
		say(VENT + Vector3(0.9 * t, maxf(GRATE * float(t < 1.0) + CloudStep.VENT * t - 0.5 * g * t * t, 0.0), 0), "crate" if t > 0.8 else "")
	check(net.cheat_log.is_empty(), "...who takes a shape in the air comes down in peace (%s)" % [net.cheat_log])
	# and nobody gets more out of it than it gives
	table(1, {2: "demon"})
	stand(2, VENT + Vector3(0, GRATE, 0))
	var high := 0.0
	for i in int(3.0 * RATE):
		say(VENT + Vector3(0, GRATE + CloudStep.VENT * (i + 1) / RATE, 0))
		high = maxf(high, net.peers[2]["valid_pos"].y)
	check(high < 22.0, "...nor does a vent take anybody higher than a pad would (%.1f m)" % high)
	net.queue_free()


# Both in Creative: a click picks them, and what one puts down goes through a cloud as it would in a game.
func _creative() -> void:
	main.open_editor()
	await steps(5)
	var ed = main.editor
	for e: Array in [["cloud_step", Vector3(-12, 3, 12), 0.0], ["ember_vent", Vector3(12, 0, 12), GRATE]]:
		var i: int = ed.place("building:" + e[0], e[1])
		await process_frame
		await steps(2)
		check(i >= 0 and ed.piece(i).get("kind", "") == e[0], "Creative places %s" % HB.KINDS[e[0]])
		var eye: Vector3 = e[1] + Vector3(0.1, 9, 0)
		ed.camera.global_position = eye
		ed.camera.look_at(eye + Vector3(0, -9, -0.001))
		var mid: Vector2 = ed.camera.unproject_position(e[1] + Vector3(0.1, 0.5, 0))
		check(ed._piece_under(mid) == i, "...a click on it picks it (%d, %d)" % [ed._piece_under(mid), i])
		check(absf(ed._place_point(mid).y - e[2]) < 0.05, "...and a thing placed there lies at %.2f m (%.2f)" % [e[2], ed._place_point(mid).y])


# A guest who tells of a vent's throw from `at`: how high the host lets them get.
func _says_thrown(role: String, form: String, at: Vector3) -> float:
	table(1, {2: role})
	net.any_copy = true
	net.peers[2]["form"] = form
	stand(2, at)
	var g: float = net._gravity()
	var high := 0.0
	for i in int(3.0 * RATE):
		var t := (i + 1) / RATE
		say(at + Vector3(0.3 * t, maxf(CloudStep.VENT * t - 0.5 * g * t * t, 0.0), 0), form)
		high = maxf(high, net.peers[2]["valid_pos"].y)
	return high


# The minion that was just sent out (the newest one there is).
func _minion() -> Node3D:
	var all := main.find_children("*", "CharacterBody3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == main.Minion and not n.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null
