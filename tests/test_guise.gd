# Skin Swap (player.gd put_on, net_game.gd "a borrowed skin"): what we are in it, what ends it, and that no angel's game is told a word that isn't an
# angel's: its row, its look, its name, its taunt, what it throws; that what hits it still hurts, and that what it throws hurts nobody.
#   godot --headless --fixed-fps 60 -s res://tests/test_guise.gd
extends "res://tests/test_cheaters.gd"

const Taunts = preload("res://scripts/taunts.gd")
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


func steps(n: int) -> void:
	for i in n:
		await physics_frame


func _ours() -> void:
	main.role = "demon"
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.loadout["demon"] = ["guise", "hound"]
	p.global_position = HERE
	p.test_input = {}
	p.hatred = 100.0
	await steps(20)
	var tall: float = p.shape_node.shape.height
	p.pivot.rotation.y = 1.0
	var faced: float = p.rotation.y + 1.0
	check(p.use_skill(0) and p.guise_left > 0.0, "(an angel's skin on)")
	check(p.body_role() == "angel" and p.shape_node.shape.height > tall * 1.4 and p._rig != null and p.role == "demon", "an angel's body, as tall as one")
	check(absf(wrapf(p.rotation.y - faced, -PI, PI)) < 0.01 and absf(p.pivot.rotation.y) < 0.01, "...that goes where it looks")
	check(p.hatred < 100.0 and p.skill_cd["guise"] > 10.0, "...it costs Hatred, and time")
	var thrown := []
	p.launched.connect(func(_o, _v, kind, _g, _s): thrown.append(kind))
	check(p.try_throw() and thrown.size() == 1, "it throws")
	var sent_out: Array = main.get_children().filter(func(n: Node) -> bool: return n.get("kind") != null and n.get("gate") != null)
	check(not sent_out.is_empty() and sent_out.all(func(n: Node) -> bool: return n.damage == 0), "...what hurts nobody")
	p.test_input = {"dir": Vector2(0, -1), "run": true}
	await steps(60)
	var a := p.global_position
	await steps(30)
	var pace: float = p.global_position.distance_to(a) * 2.0
	check(pace < p.ANGEL_SPEED * p.RUN_MULTIPLIER * 1.02 and pace > p.ANGEL_SPEED * 1.3, "no faster than an angel runs (%.1f m/s)" % pace)
	p.test_input = {"fly": true}
	await steps(10)
	check(not p.flying, "no flying in it")
	p.test_input = {}
	p.guise_left = 0.05
	await steps(10)
	check(p.body_role() == "demon" and absf(p.shape_node.shape.height - tall) < 0.001 and p.guise.is_empty(), "then it is itself again")
	p.put_on(main.worn_outfits()["angel"], 8.0)
	check(p.body_role() == "angel" and p.use_skill(1) and p.body_role() == "demon" and p.hound_left > 0.0, "another trick, and it is over")
	p.hound_left = 0.0
	p.put_on(main.worn_outfits()["angel"], 8.0)
	p.become_possessed("furniture/lamp_standing", HERE, 0.0, -1)
	await steps(3)
	check(p.guise_left == 0.0 and p.possessed_type != "", "a prop, and it is over")
	p.unpossess()
	p.put_on(main.worn_outfits()["angel"], 8.0)
	p.set_role("angel")
	check(p.guise_left == 0.0 and p.guise.is_empty(), "caught, and it is over")
	# no room for somebody that tall
	p.set_role("demon")
	p.global_position = HERE
	await steps(5)
	var slab := block(HERE + Vector3(0, 2.0, 0), Vector3(6, 1.2, 6))   # (1.3 m of room)
	await steps(3)
	p.skill_cd.clear()
	check(not p.use_skill(0), "not where an angel can't stand")
	p.put_on(main.worn_outfits()["angel"], 8.0)   # (the host's word came when we were in there already)
	await steps(20)
	check(p.crouched and p.global_position.y < 0.3 and p.global_position.y > -0.3, "...and if the word comes in there, it stays down")
	slab.free()
	p.take_off_guise()


func row_of(states: Array, eid: int) -> Array:
	for s: Array in states:
		if s[0] == eid:
			return s
	return []


func told(to: int, method: String) -> Array:
	return sent(to, method).map(func(m: Array) -> Array: return m[2])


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
	table(3, {2: "demon", 3: "angel", 4: "demon"})
	net.peers[1]["in_round"] = false   # (so that 3 is the one to be copied)
	net.peers[2]["loadout"]["demon"] = ["guise", "fly"]
	net.peers[2]["hatred"] = 100.0
	net.peers[3]["name"] = "Cal"
	net.peers[3]["outfits"] = {"angel": {"skin": "TallKnight", "mark": "his"}, "demon": {}}
	for id in [2, 3, 4]:
		stand(id, HERE + Vector3(id, 0, 0))
		if not net.peers[id].has("outfits"):
			net.peers[id]["outfits"] = net._clean_outfits({})
	var two: int = net.peers[2]["eid"]
	var r = net._get_or_make_remote(two)
	r.apply_state(HERE, 0.0, "", "demon")
	await physics_frame
	var tall: float = r._shape.shape.height
	var was: Dictionary = net.peers[2]["outfits"]["demon"]
	net.peers[2]["look"] = Vector2(0.2, 0.4)
	net.peers[2]["aura"] = "heal"
	net.peers[2]["aura_until"] = net.clock + 50.0
	wire.sent.clear()
	check(net._skill_allowed(2, "guise", net.peers[2]["pos"] + Vector3.UP), "(the host lets it)")
	main.mode = "online"
	main.authority_skill(r, 2, "guise", HERE, Vector3.FORWARD, HERE, -1)
	main.mode = "practice"
	check(net.peers[2].has("guise") and net.peers[2]["guise"]["as"] == "Cal", "an angel in the round is borrowed from")
	var early := row_of(net._states_for(3), two)
	check(early[4] == "demon", "(for a moment nothing shows: the word of how it looks is on its way)")
	net.clock += net.GUISE_TELL + 0.01
	net._tick_guises()
	var row := row_of(net._states_for(3), two)
	check(row[4] == "angel" and row[3] == "" and row[5] == "" and row[6] == false and row[8] is Vector2, "to an angel's game it is an angel's row: no aura of a demon's, and it looks about %s" % [row])
	check(row.size() == early.size(), "...as long as any")
	check(row_of(net._states_for(4), two)[4] == "demon", "its own side is told the truth")
	var names: Array = told(3, "s_roster")
	check(not names.is_empty() and row_of(names[-1][0], two) == [two, "Cal", "angel"], "...the name over its head")
	var looks: Array = told(3, "s_looks")
	check(not looks.is_empty() and looks[-1][0][two] == net.peers[3]["outfits"]["angel"], "...and what he wears")
	check(told(4, "s_roster").is_empty() and told(4, "s_looks")[-1][0][two] == was, "(its own side: as ever)")
	check(told(3, "t_guise").is_empty() and told(3, "s_fx").is_empty(), "no other word about it to an angel")
	check(told(2, "t_guise").size() == 1 and told(2, "t_guise")[0][1] == Skills.guise_time(), "its own game puts it on")
	check(r._shape.shape.height > tall * 1.4, "what hits it finds it as tall as it looks")
	net._send_rosters()
	check(row_of(told(3, "s_roster")[-1][0], two)[1] == "Cal" and told(3, "s_looks")[-1][0][two] == net.peers[3]["outfits"]["angel"], "whoever comes, goes or changes clothes meanwhile: nothing slips out")
	# its taunts and throws
	wire.sent.clear()
	wire.sender = 2
	net.peers[2]["last_taunt"] = -10.0
	net.c_taunt(Taunts.pick_random("angel", ""))
	check(told(3, "s_taunt").size() == 1, "it taunts as an angel")
	net.phase = "hunting"
	var throws: int = net.peers[2]["throws"]
	net.c_throw(net.peers[2]["pos"] + Vector3.UP * 1.3, Vector3(0, 0, -20), "holy_light", 4.0, 1)
	check(told(3, "s_projectile").size() == 1 and net.cheat_log.is_empty(), "it throws as an angel")
	var flying: Array = main.get_children().filter(func(n: Node) -> bool: return n.get("shooter") == r)
	check(flying.size() == 1 and flying[0].damage == 0 and net.peers[2]["throws"] == throws and not net.peers[2].get("throw_log", {}).has(1), "...and it can hurt nobody, whatever its game says")
	net.c_hit_claim(1, net.peers[4]["eid"], net.peers[4]["pos"])
	check(net.peers[4]["hp"] == 1.0, "...not by claiming it did either")
	# what is thrown at it
	wire.sender = 3
	net.peers[3]["throw_log"] = {7: {"origin": net.peers[2]["pos"] + Vector3(0, 1, 5), "vel": Vector3(0, 0, -20), "g": 0.0, "t": net.clock, "used": false}}
	net.peers[2]["hist"] = [[net.clock + 0.2, net.peers[2]["pos"]]]
	net.c_hit_claim(7, two, net.peers[2]["pos"] + Vector3(0, 1, 0))
	check(net.peers[2]["hp"] < 1.0, "a blessing that hits it hurts")
	net.peers[3]["throw_log"][8] = net.peers[3]["throw_log"][7].duplicate()
	net.c_hit_claim(8, net.peers[3]["eid"], HERE)
	check(net.cheat_log.is_empty(), "an angel that hits an angel: nothing said")
	# the end
	wire.sent.clear()
	net.clock += Skills.guise_time()
	net._tick_guises()
	check(not net.peers[2].has("guise") and row_of(net._states_for(3), two)[4] == "demon", "the time is up: a demon again")
	check(row_of(told(3, "s_roster")[-1][0], two)[1] == "" and told(3, "s_looks")[-1][0][two] == was and absf(r._shape.shape.height - tall) < 0.001, "...in every way")
	net.guise_on(2)
	net.clock += 0.5
	net.peers[2]["form"] = "crate"
	var hidden := row_of(net._states_for(3), two)
	net._tick_guises()
	check(hidden[4] == "demon" and not net.peers[2].has("guise"), "a prop: over")
	net.peers[2]["form"] = ""
	net.guise_on(2)
	net.peers[2]["skill_ready"] = {}
	net.peers[2]["loadout"]["demon"] = ["guise", "hound"]
	net.peers[2]["hatred"] = 100.0
	net._skill_allowed(2, "hound", net.peers[2]["pos"] + Vector3.UP)
	check(not net.peers[2].has("guise"), "another trick: over")
	net.guise_on(2)
	net._reset_round_mirrors(net.peers[2])
	check(not net.peers[2].has("guise") and r.guise.is_empty(), "a new round: over")
	# the host's own screen
	net.peers[1]["in_round"] = true
	net.peers[1]["role"] = "angel"
	net.peers[1]["name"] = "Cal"
	net.guise_on(2)
	net.clock += 0.5
	net._tick_guises()
	check(r.guise_seen and r._nameplate.text == "Cal" and r.role == "demon", "a host who is an angel sees an angel, name and all")
	net.peers[1]["role"] = "demon"
	net._tick_guises()
	check(not r.guise_seen and r._shape.shape.height > tall * 1.4, "one who is a demon sees one of their own")
	net._guise_off(2)
	# a guest's game
	r.team = "angel"
	r.player_name = "Cal"
	r.set_outfit({"skin": "TallKnight"})
	check(r._visual_role == "demon" and r._shown_name() == "", "a guest's game waits for the word that it is one before it shows a thing")
	r.apply_state(HERE, 0.0, "", "angel")
	check(r._visual_role == "angel" and r._nameplate.text == "Cal", "...then all at once")
	net.queue_free()
