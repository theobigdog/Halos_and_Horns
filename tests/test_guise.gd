# Skin Swap (player.gd put_on, net_game.gd "a borrowed skin"): what we are in it, what ends it, and that no angel's game is told a word that isn't an
# angel's: its row, its look, its name, its taunt, what it throws; that what hits it still hurts, and that what it throws hurts nobody;
# and that the name over it is there only for whoever can see it, never through a wall.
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
	await _walls()
	net.queue_free()


# Ted, Jan 1: "Can we make it such that you just don't see the Skin Swapped demon's information through walls?" The name over a borrowed skin is on an angel's
# screen only while that angel can see the body; a real angel's is there as ever.
const SEER := HERE + Vector3(0, 0, 8)

func look(seconds := 0.11) -> void:
	net.clock += seconds
	net._tick_guises()


# The name of that body in the last list sent to them.
func named(viewer: int, eid: int) -> String:
	var lists := told(viewer, "s_roster")
	return "(no list)" if lists.is_empty() else str(row_of(lists[-1][0], eid)[1])


# Angel 3 sees it, then these stand in between ([middle, size] each): is the name gone at the next look?
func hides(what: Array, behind := false, to := Vector2.ZERO) -> bool:
	net._guise_off(2)
	wire.sender = 3
	net.clock += 1.0 / RATE
	net.c_state(SEER, 0.0, "", false, false, Transform3D.IDENTITY, -1.0, -1.0, to, null, behind)
	net.guise_on(2)
	net.peers[2]["guise"]["as"] = "Cal"   # (not by chance the other angel)
	look()
	net._send_rosters()
	var was := named(3, net.peers[2]["eid"])
	var stood := what.map(func(b: Array) -> StaticBody3D: return block(b[0], b[1]))
	await steps(3)
	look()
	var gone := named(3, net.peers[2]["eid"]) == ""
	for b: StaticBody3D in stood:
		b.free()
	await steps(3)
	check(was == "Cal", "(seen at first)")
	return gone


func _walls() -> void:
	table(5, {2: "demon", 3: "angel", 4: "demon", 5: "angel", 6: "demon"})
	net.peers[1]["in_round"] = false
	net.peers[3]["name"] = "Cal"
	net.peers[5]["name"] = "Cal"   # (whoever is borrowed from is called that)
	var at := {2: HERE, 3: SEER, 4: HERE + Vector3(-12, 0, 0), 5: HERE + Vector3(3, 0, 0), 6: HERE + Vector3(12, 0, 0)}
	for id: int in at:
		stand(id, at[id])
		net.peers[id]["outfits"] = net._clean_outfits({})
		var body = net._get_or_make_remote(net.peers[id]["eid"])
		body.snap = true
		body.apply_state(at[id], 0.0, "", net.peers[id]["role"])
	await steps(3)
	var two: int = net.peers[2]["eid"]
	var five: int = net.peers[5]["eid"]
	wire.sent.clear()
	net.guise_on(2)
	net.peers[5]["name"] = "Ann"
	check(named(3, two) == "Cal", "in plain sight: the name is there from the start")
	look(net.GUISE_TELL + 0.01)
	check(told(3, "s_roster").size() == 1, "(and nothing more is said while nothing changes)")
	wire.sent.clear()
	var wall := block(HERE + Vector3(0, 3, 4), Vector3(14, 6, 0.3))
	await steps(3)
	look()
	check(named(3, two) == "", "behind a wall: no name, at the first look")
	check(named(3, five) == "Ann", "...a real angel's goes on showing")
	check(row_of(told(3, "s_roster")[-1][0], two) == [two, "", "angel"], "...and the list says nothing else")
	var words := {}
	for m: Array in wire.sent:
		words["%d %s" % [m[0], m[1]]] = true
	check(words.keys() == ["3 s_roster"], "...to that angel alone and in no other word; the one on its side of the wall keeps the name %s" % [words.keys()])
	check(row_of(net._states_for(3), two)[4] == "angel", "...it is an angel's row as before")
	net._send_rosters()
	check(named(3, two) == "" and named(5, two) == "Cal" and named(4, two) == "", "whoever comes or goes meanwhile: it doesn't slip out, and demons are told no names")
	# what such a list does in the game of whoever gets it
	var list: Array = told(3, "s_roster")[-1][0]
	var r = net.remotes[two]
	var ann = net.remotes[five]
	r.set_guise({}, false, false)
	net._apply_roster(list)
	r.apply_state(HERE, 0.0, "", "angel")
	check(r._visual_role == "angel" and r._nameplate.text == "" and ann._nameplate.text == "Ann" and ann._nameplate.no_depth_test,
			"on their screen: an angel without a name, and the real one's through the wall")
	r.apply_state(HERE, 0.0, "", "demon")
	wire.sent.clear()
	wall.global_position.y = 60.0
	await steps(3)
	look()
	check(told(3, "s_roster").is_empty(), "the wall gone: not at the first look")
	look()
	look()
	check(named(3, two) == "Cal", "...but a moment later the name is back")
	wire.sent.clear()
	for i in 20:
		wall.global_position.y = 3.0 if i % 2 == 0 else 60.0
		await steps(2)
		look()
	check(told(3, "s_roster").size() == 1, "in and out of sight at every look: it stays away, no flicker (%d)" % told(3, "s_roster").size())
	wall.free()
	await steps(3)
	# what hides it and what doesn't
	var tall: float = Bodies.height_for("angel")
	check(not await hides([]), "nothing in between: there")
	check(await hides([[HERE + Vector3(0, 1.5, 4), Vector3(3, 3, 3)]]), "a block as big as a cart: hides it")
	check(not await hides([[HERE + Vector3(0, 2, 1), Vector3(0.15, 4, 0.15)]]), "a post: doesn't")
	check(not await hides([[HERE + Vector3(0, 0.5, 4), Vector3(14, 1.0, 0.3)]]), "a wall up to its waist: doesn't")
	var over := [HERE + Vector3(0, tall * 0.6, 4), Vector3(14, tall * 1.2, 0.3)]
	check(await hides([over]), "one a little taller than they are: does, for somebody who looks through their own eyes")
	check(not await hides([over], true, Vector2(-0.35, 0)), "...not for one whose camera looks over it from behind them")
	check(await hides([over, [SEER + Vector3(0, 3, 0.6), Vector3(14, 6, 0.3)]], true, Vector2(-0.35, 0)), "...unless there is a wall at their back: no camera in there")
	# somebody in between
	var mid := HERE + Vector3(0, 0, 4)
	var big := ""
	for k: String in PropLib.type_names():
		var d := PropLib.dims(k)
		if d.y > tall * 1.1 and minf(d.x, d.z) > 0.9 and (big == "" or d.y < PropLib.dims(big).y):
			big = k
	for e: Array in [[5, "", "another angel", false], [6, "", "a demon in its own body", false], [6, big, "a disguise as big as that (%s)" % big, true]]:
		var body = net.remotes[net.peers[e[0]]["eid"]]
		body.apply_state(mid, 0.0, e[1], net.peers[e[0]]["role"])
		await steps(3)
		for i in 4:
			look()
		net._send_rosters()
		check((named(3, two) == "") == e[3], "%s in between: %s" % [e[2], "hides it, as that prop would" if e[3] else "doesn't hide it"])
		if e[3]:
			body.vanish(5.0)
			for i in 4:
				look()
			check(named(3, two) == "Cal", "...but not one nobody can see: that would tell where it is")
			body.show_again()
		body.apply_state(at[e[0]], 0.0, "", net.peers[e[0]]["role"])
	await steps(3)
	# while the demons hide
	net._guise_off(2)
	net.phase = "hiding"
	net.phase_time = 20.0
	net.guise_on(2)
	net.peers[2]["guise"]["as"] = "Cal"
	look()
	check(net._kept_dark(3) and named(3, two) == "", "while the angels' screens are dark: no name")
	net.phase = "hunting"
	for i in 4:
		look()
	check(named(3, two) == "Cal", "...till the hunt")
	# caught, and now an angel too
	net.peers[6]["role"] = "angel"
	net.peers[6]["pos"] = SEER
	look()
	check(named(6, two) == "Cal", "whoever becomes an angel meanwhile sees what an angel sees")
	# the host's own screen
	net._guise_off(2)
	var p: CharacterBody3D = main.player
	p.set_role("angel")
	p.test_input = {}
	p.global_position = SEER
	net.peers[1]["in_round"] = true
	net.peers[1]["role"] = "angel"
	net.peers[1]["pos"] = SEER
	net.peers[2]["aura"] = "heal"
	net.peers[2]["aura_until"] = net.clock + 50.0
	net._apply_roster(net._roster_for(1))
	net.guise_on(2)
	net.peers[2]["guise"]["as"] = "Cal"
	await steps(10)
	look(net.GUISE_TELL + 0.01)
	net._relay_states()
	check(r.guise_seen and r._nameplate.text == "Cal" and r._aura.kind == "", "a host who is an angel: the name in plain sight, and no glow of a demon's")
	wall = block(HERE + Vector3(0, 3, 4), Vector3(14, 6, 0.3))
	await steps(3)
	look()
	check(r.guise_seen and r._nameplate.text == "" and ann._nameplate.text == "Ann", "...behind a wall none, and the real angel's as ever")
	net._send_rosters()
	check(r._nameplate.text == "" and ann._nameplate.text == "Ann", "...whoever comes or goes")
	wall.free()
	await steps(3)
	for i in 4:
		look()
	check(r._nameplate.text == "Cal", "...and back again")
	net._guise_off(2)
	check(r._nameplate.text == "" and r.role == "demon", "over: a demon, and no name")
