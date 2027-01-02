# Hound Out of Hell (hound_form.gd): how fast, how low and for how long; what ends it; that the others see it, and hit it, as low as it is; and the host:
# an honest one is let run, on a good line and on a bad one, and nobody runs on like that when it is over.
#   godot --headless --fixed-fps 60 -s res://tests/test_hound.gd
extends "res://tests/test_cheaters.gd"

const HoundForm = preload("res://scripts/hound_form.gd")
const HERE := Vector3(0, 0.1, 28)


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 90, "ceiling": 60, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	await _ours()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func at_start(form := "") -> void:
	var p: CharacterBody3D = main.player
	p.test_input = {}
	p.skill_cd.clear()
	p.hatred = 100.0
	p.hound_left = 0.0
	p.global_position = HERE
	p.velocity = Vector3.ZERO
	if form == "" and p.possessed_type != "":
		p.unpossess()
	elif form != "":
		p.become_possessed(form, HERE, 0.0, -1)
	for i in 20:
		await physics_frame


func pace(frames := 60) -> float:
	var p: CharacterBody3D = main.player
	var a := p.global_position
	for i in frames:
		p.sprint_stamina = p.SPRINT_MAX
		await physics_frame
	return Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length() * 60.0 / frames


func _ours() -> void:
	main.role = "demon"
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.loadout["demon"] = ["hound", "fly"]
	await at_start()
	var tall: float = p.shape_node.shape.height
	p.test_input = {"dir": Vector2(0, -1), "run": true}
	await pace(20)
	var legs: float = await pace(40)
	check(p.use_skill(0), "(down on all fours)")
	await pace(20)
	var fours: float = await pace(40)
	check(absf(fours / legs - Skills.hound_speed()) < 0.03 and Skills.hound_speed() > 1.0 and Skills.hound_speed() < 1.35, "a little faster: %.1f m/s, %.1f on two legs" % [fours, legs])
	check(absf(p.shape_node.shape.height - Bodies.low_height(Bodies.make_shape("demon"))) < 0.001 and p.shape_node.shape.height < tall * 0.7, "...and low: %.2f m, not %.2f" % [p.shape_node.shape.height, tall])
	check(p.hatred < 100.0 and p.skill_cd["hound"] > 8.0, "...it costs Hatred, and isn't ready again for a good while (%.0f s)" % p.skill_cd["hound"])
	check(p._rig.hound and p._rig._playing == HoundForm.NAME, "...and looks like it")
	p.test_input = {"fly": true}
	for i in 20:
		await physics_frame
	check(not p.flying, "no flying on four legs")
	p.test_input = {}
	for i in int((Skills.hound_time() - 1.2) * 60.0):
		await physics_frame
	check(p.hound_left == 0.0 and absf(p.shape_node.shape.height - tall) < 0.001, "after %.0f s it is up again" % Skills.hound_time())
	for i in 3:
		await physics_frame
	check(not p._rig.hound, "...and looks it")
	# under something low it stays down till it is out
	await at_start()
	var slab := block(HERE + Vector3(0, 1.5, -6), Vector3(6, 1.2, 8))   # (0.8 m of room under it)
	await physics_frame
	await physics_frame
	p.test_input = {"dir": Vector2(0, -1)}
	p.use_skill(0)
	for i in 60:
		await physics_frame
	var in_there: float = p.global_position.z
	p.test_input = {}
	p.hound_left = 0.02
	for i in 20:
		await physics_frame
	check(in_there < HERE.z - 3.0 and p.crouched and p.global_position.y < 0.3, "it runs in under a slab, and stays down in there when it is over")
	slab.free()
	for i in 5:
		await physics_frame
	check(not p.crouched, "...till there is room")
	# as a prop
	await at_start("furniture/lamp_standing")
	check(p.possessed_type != "" and p.use_skill(0) and p.possessed_type == "" and p.hound_left > 0.0, "a prop turns back into itself first")
	p.become_possessed("furniture/lamp_standing", p.global_position, 0.0, -1)
	for i in 3:
		await physics_frame
	check(p.hound_left == 0.0, "...and becoming a prop ends it")
	await at_start()
	p.hatred = Skills.hatred_cost("hound") - 5.0
	check(not p.use_skill(0), "not without the Hatred")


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
	var run: float = net.run_speed("demon", "")
	for every: float in [1.0 / RATE, 0.25]:
		for late: float in [0.0, 0.3]:
			fresh()
			var z := HERE.z
			var t := 0.0
			var told := false
			while t < Skills.hound_time() + 1.0:
				if not told and t >= late:
					told = true
					check(net._skill_allowed(2, "hound", Vector3(0, 1.0, z)), "(the host lets it)")
				z -= run * (Skills.hound_speed() if t < Skills.hound_time() else 1.0) * every
				say(Vector3(0, 0.1, z), "", every)
				t += every
			check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "an honest one, %.2f s between words, the key %.1f s late: nothing to say %s" % [every, late, net.cheat_log])
	fresh()
	net._skill_allowed(2, "hound", HERE + Vector3.UP)
	var far := 0.0
	var i := 0
	while i < 15 * RATE:
		var was: Vector3 = net.peers[2]["valid_pos"]
		say(was + Vector3(0, 0, -run * 1.35 / RATE * (1.0 if int(i / RATE / 2.0) % 2 == 0 else -1.0)))
		far += was.distance_to(net.peers[2]["valid_pos"])
		i += 1
	check(got("moving too fast") and far < run * 1.35 * 15.0 * 0.98, "whoever runs on like that when it is over is told off (%.0f m, not %.0f)" % [far, run * 1.35 * 15.0])
	# what the others see, and can hit
	table(2, {2: "demon", 3: "angel"})
	net.peers[2]["loadout"]["demon"] = ["hound", "fly"]
	stand(2, HERE)
	stand(3, HERE + Vector3(5, 0, 0))
	var two: int = net.peers[2]["eid"]
	var r = net._get_or_make_remote(two)
	r.apply_state(HERE, 0.0, "", "demon")
	await physics_frame
	var tall: float = r._shape.shape.height
	wire.sent.clear()
	main.mode = "online"
	main.authority_skill(r, 2, "hound", HERE, Vector3.FORWARD, HERE, -1)
	main.mode = "practice"
	check(not sent(3, "s_fx").is_empty(), "everybody is told")
	check(r._hounds > 1.0 and r._shape.shape.height < tall * 0.7, "...and it is as low to what they throw as it looks (%.2f m, not %.2f)" % [r._shape.shape.height, tall])
	r._run_on(0.01)
	check(r._visual.hound, "...on all fours")
	r._run_on(20.0)
	check(r._hounds <= 0.0 and absf(r._shape.shape.height - tall) < 0.001 and not r._visual.hound, "...till it gets up")
	check("hound" in net.OF_DEMONS, "an angel whose screen is still dark isn't told where it was")
	net.queue_free()


func fresh() -> void:
	table(1, {2: "demon"})
	net.peers[2]["loadout"]["demon"] = ["hound", "fly"]
	net.peers[2]["hatred"] = 100.0
	stand(2, HERE)
	for i in 10:
		say(HERE)
