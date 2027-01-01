# What the other players' games are shown, and what one of them can do to the host's (Dec 22): Invisibility while flying,
# the same prop again after E, somebody who joins mid-round, raised Custom rules, a group deleted in Build together, and a
# hacked game's floods and huge names. The host is the real game; the guests are the real net_game.gd over ENet on this
# computer, each under a stand-in for main.gd (as test_lobby_ready.gd).
#   godot --headless -s res://tests/test_seen_online.gd [-- --port=47861]
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const Characters = preload("res://scripts/characters.gd")
const MapData = preload("res://scripts/map_data.gd")
const Comeback = preload("res://scripts/comeback.gd")

const OVEN := "restaurant/oven"
const CANDLE := "dungeon/candle"


class Me extends Node3D:
	var burning := 0.0
	func teleport_to(to: Vector3) -> void: position = to   # (the angels are set down where they fall from as the hunt begins)


class Ed extends RefCounted:
	var got := []            # every edit sent to us
	var online = null
	var map := {"pieces": []}
	func set_builders(_l) -> void: pass
	func index_of(_id: String) -> int: return -1
	func apply_remote(ops: Array, check: Callable) -> void: got.append_array(ops.map(check).filter(func(o): return o != null))
	func claim_denied(_p) -> void: pass
	func set_can_edit(_a) -> void: pass
	func host_lets_keep(_no, _may) -> void: pass


# As much of main.gd as a guest's net_game.gd needs.
class Guest extends Node3D:
	enum State { LOBBY, HIDING, HUNTING, ENDED }
	var state := State.HIDING
	var role := "angel"
	var game_build := 0
	var game_version := "dev"
	var loadout := {"angel": ["dash", "cherub"], "demon": ["possess", "fly"]}
	func skills_now() -> Dictionary: return loadout
	var map_data := {}
	var outfits := {"angel": {}, "demon": {}}
	var net
	var id := 0
	var player := Me.new()
	var editor = null
	var muted := {}
	var shown := []          # every effect we were sent
	var back := {}           # what we were told as we took our own place back
	var told := ""           # the last word as the connection ended
	func worn_outfits() -> Dictionary: return outfits
	func online_back(b: Dictionary) -> void: back = b
	func in_online_round() -> bool: return true
	func map_pending() -> bool: return false
	func take_map(m, _text, then) -> void:
		map_data = m
		then.call()
	func fx(kind: String, args: Array) -> void: shown.append([kind, args])
	func online_next_round(_k, _s, _n, _l) -> void: pass
	func online_vote_open(_c, _n) -> void: pass
	func online_vote_count(_n) -> void: pass
	func online_vote_done(_c, _e, _n) -> void: pass
	func online_round_start(_s, _r, _p, _ph, _t) -> void: pass
	func online_lobby(_n, _p) -> void: pass
	func online_scoreboard(_r) -> void: pass
	func online_phase(_p, _s) -> void: pass
	func online_count(_n) -> void: pass
	func online_round_end(_m) -> void: pass
	func online_back_to_lobby() -> void: pass
	func online_disconnected(m) -> void: told = m
	func online_build_start(_m, _a) -> void: editor = Ed.new()
	func online_build_end() -> void: editor = null
	func house_told(_d) -> void: pass
	func ask_password(_wrong) -> void: pass
	func set_bonuses_changed(_l) -> void: pass
	func announce(_t) -> void: pass
	func still_warning(_s) -> void: pass
	func forced_taunt(_n) -> void: pass
	func apply_prop_state(_a, _b) -> void: pass

var failures := 0
var passes := 0
var port := 47861
var main
var net
var guests := []
var _count := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


# Until it's so, or `seconds` have gone by.
func wait_for(so: Callable, seconds := 10.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > until:
			return false
		await process_frame
	return true


func pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func new_guest() -> Guest:
	_count += 1
	var top := SubViewport.new()   # (a world of their own: their copies of everybody mustn't bump into the host)
	top.own_world_3d = true
	top.name = "G%d" % _count
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	var g := Guest.new()
	g.name = main.name
	g.game_build = main.game_build
	top.add_child(g)
	g.net = NetGame.new()
	g.net.name = "Net"
	g.net.main = g
	g.add_child(g.net)
	g.net.set_physics_process(false)   # (nobody walking about)
	guests.append(g)
	return g


func join(who: String) -> Guest:
	var g := new_guest()
	var had: Array = net.peers.keys()
	g.net.join("127.0.0.1", port, who)
	await wait_for(func(): return net.peers.size() == had.size() + 1 and net._loaders() == 0)
	for id in net.peers:
		if not id in had:
			g.id = id
	return g


func leave(g: Guest) -> void:
	g.net.leave()
	guests.erase(g)
	await wait_for(func(): return not net.peers.has(g.id))


# How a prop stands: every part's place, turn, size and whether it shows.
func looks(v: Node) -> Array:
	var out := []
	if not is_instance_valid(v):
		return out
	for n in v.find_children("*", "Node3D", true, false):
		if n.is_queued_for_deletion():
			continue
		var t: Transform3D = n.transform
		var a := [n.visible]
		for k in [t.origin, t.basis.x, t.basis.y, t.basis.z]:
			a.append((k as Vector3).snapped(Vector3.ONE * 0.01) + Vector3.ZERO)
		if n is Light3D or n is GPUParticles3D or n is CPUParticles3D:
			continue   # (a flame flickers)
		out.append([str(v.get_path_to(n)).get_file() if not "@" in str(n.name) else n.get_class(), a])
	return out


func same(a: Node, b: Node) -> bool:
	return looks(a) == looks(b)


func mine() -> Node:
	return main.player._prop_visual()


# The host's disguise as `g` draws it.
func theirs(g: Guest):
	return g.net.remotes[net.my_eid]._visual if g.net.remotes.has(net.my_eid) else null


func _run() -> void:
	main._save_settings()
	_places()
	main.join_port = str(port)
	main.my_name = "Abe"
	main._on_host_pressed()
	net = main.net
	net.any_copy = true   # (the guests here turn into props the map has none of)
	net.hide_time = 600.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	var ben: Guest = await join("Ben")
	var cal: Guest = await join("Cal")
	check(net.peers.size() == 3, "(three players)")
	await _hacked(ben, cal)
	main.loadout["demon"] = ["possess", "fly"]
	net.send_loadout(main.loadout)
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "demon"}
	net.start_round()
	net.phase_time = 600.0
	await wait_for(func(): return ben.net.remotes.size() == 2 and cal.net.remotes.size() == 2)
	await pause(0.5)
	check(not ben.net.remotes[net.my_eid]._has_state and cal.net.remotes[net.my_eid]._has_state, "while the demons hide, an angel's game has no idea where they are, and a demon's has")
	net._set_phase("hunting", 600.0)
	await _same_prop(ben, cal)
	await _vanishing(ben)
	await _dressed(ben)
	await _late()
	await _comebacks(ben, cal)
	await _last_demon()
	await _building(guests[0])
	print("\n%s: %d passed, %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", passes, failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


# ---- a hacked game's floods and huge names ----
func _hacked(ben: Guest, cal: Guest) -> void:
	var sets := []
	for m in Characters.matching_sets("angel").slice(0, 2):
		sets.append({"angel": Characters.clean_outfit(m[1], "angel"), "demon": Characters.clean_outfit(Characters.matching_sets("demon")[0][1], "demon")})
	check(sets.size() == 2 and sets[0] != sets[1], "(two looks to change between)")
	await pause(0.6)
	var t := Time.get_ticks_usec()
	for i in 4:
		NetGame._clean_outfits(sets[i % 2])
	var one := (Time.get_ticks_usec() - t) / 4000.0
	for i in 301:
		ben.net.c_outfits.rpc_id(1, sets[i % 2])
	var longest := 0.0
	var until := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < until:
		t = Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - t) / 1000.0)
	print("      (one look checked: %.1f ms; the longest frame with 301 of them sent at once: %.0f ms)" % [one, longest])
	check(longest < one * 40.0, "a flood of new looks doesn't hold the host up")
	check(net.peers[ben.id]["outfits"] == sets[0], "...and the last of them is the one they wear")
	# (somebody trying looks on: every one a little later than the last)
	for i in 5:
		cal.net.send_outfits(sets[i % 2])
		await pause(0.12)
	cal.net.send_outfits(sets[1])
	await pause(1.2)
	check(net.peers[cal.id]["outfits"] == sets[1], "an honest player's last change of look always counts")
	cal.net.send_outfits(sets[0])
	await pause(0.1)
	cal.net.send_outfits(sets[1])
	await wait_for(func(): return net.peers[cal.id].has("outfit_next"), 0.3)
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "angel"}
	net.start_round()
	check(net._looks()[net.peers[cal.id]["eid"]] == sets[1]["angel"], "...one made just before a round starts too")
	net.host_stop_round()
	await pause(0.3)

	t = Time.get_ticks_usec()
	var n: String = net._clean_name("Zoé".repeat(20000))
	var took := (Time.get_ticks_usec() - t) / 1000.0
	print("      (a name of 60,000 letters: %.0f ms)" % took)
	check(took < 50.0 and n == "ZoéZoéZoéZoéZoéZ", "a huge name is cut short before it's looked through")
	check(net._clean_name("  Zoé the Great, 1st ") == "Zoé the Great, 1" and net._clean_name("Ben") == "Ben2" and net._clean_name("\u200b\u200b") == "Player"
			and net._clean_name("xx dick-bubble xx") == "xx dick-bubble x", "ordinary names come out as they did, and none is swapped for another")


# ---- the same kind of prop again after E ----
func _same_prop(ben: Guest, cal: Guest) -> void:
	var p = main.player
	for type in [OVEN, CANDLE]:
		p.force_possess(type)
		await wait_for(func(): return theirs(ben) != null and ben.net.remotes[net.my_eid].form == type)
		await pause(0.2)
		check(same(mine(), theirs(ben)), "%s: looks the same to the others" % type)
		check(p.try_animate(), "(E)")
		await pause(1.6)
		var lit := looks(theirs(ben))
		check(same(mine(), theirs(ben)) and lit != looks(PropLib.make_visual(type)), "...E: open or lit for the others too")
		p.force_possess(type)
		await pause(0.6)
		check(not same(mine(), theirs(ben)) == false and looks(theirs(ben)) != lit, "...the same prop again: as new for the others too")
		await pause(PropLib.PropAnims.COOLDOWN)
		p.try_animate()
		await pause(1.6)
		check(same(mine(), theirs(ben)), "...and E again")
		p.unpossess()
		await pause(0.3)
	# a guest who does it: on the host's screen and another guest's
	var rec: Dictionary = net.peers[cal.id]
	var at: Vector3 = rec["pos"]
	var say := func(form: String) -> void:
		for i in 6:
			cal.net.c_state.rpc_id(1, at, 0.0, form, false)
			await pause(0.04)
	await say.call(OVEN)
	await wait_for(func(): return rec["form"] == OVEN and ben.net.remotes[rec["eid"]].form == OVEN)
	cal.net.on_local_animate(1)
	await pause(1.6)
	var fresh: Node3D = PropLib.make_visual(OVEN)
	root.add_child(fresh)
	var host_sees = net.remotes[rec["eid"]]
	var ben_sees = ben.net.remotes[rec["eid"]]
	check(not same(host_sees._visual, fresh) and same(host_sees._visual, ben_sees._visual), "a guest's oven opens for the host and for the others")
	if cal.net.has_method("on_local_form"):
		cal.net.on_local_form()   # (what their game calls as they take the next oven)
	await say.call(OVEN)
	await pause(0.3)
	check(same(host_sees._visual, fresh) and same(ben_sees._visual, fresh), "...they take another oven: shut again for both")
	# nobody can send it more often than they press
	var had: Node = ben_sees._visual
	for i in 5:
		cal.net.c_animate.rpc_id(1, 0)
	await pause(0.3)
	check(ben_sees._visual == had, "\"as new\" without a press in between: ignored")
	fresh.queue_free()
	await say.call("")


# ---- a look picked at the shrine, mid-round ----
# What a body is made of: how many points each of its meshes has (not their size: wings fold and open).
func made_of(body: Node) -> Array:
	var out := []
	for m in body.find_children("*", "MeshInstance3D", true, false) if body != null else []:
		var points := 0
		for i in m.mesh.get_surface_count() if m.mesh is ArrayMesh else 0:
			points += m.mesh.surface_get_array_len(i)
		out.append(points)
	out.sort()
	return out


# In either view it is on our own body and on everybody else's screen (Ted, Dec 22: in first person, which angels start in,
# only the others saw it).
func _dressed(ben: Guest) -> void:
	var p = main.player
	var was: Vector3 = p.global_position
	p.flying = false
	for head in ["Gargoyle", "FallenPaladin"]:
		p.global_position = main.SHRINE_POS + Vector3(1, 0.3, 0)
		p.velocity = Vector3.ZERO
		await pause(0.3)
		main._try_open_shrine()
		for m in Characters.matching_sets("demon"):
			if m[1]["head"] == head:
				for b in main._shrine_look.get_children():
					if b.tooltip_text == m[0]:
						b.pressed.emit()
		main._confirm_shrine()
		await wait_for(func(): return not main.shrine_panel.visible)
		var view := "first" if p.first_person["demon"] else "third"
		check(main.outfits["demon"]["head"] == head and net.cheat_log.is_empty(), "(online, a demon in %s person picks %s at the shrine)" % [view, head])
		await wait_for(func(): return ben.net.remotes[net.my_eid].outfit.get("head") == head, 4.0)
		await pause(0.3)
		var fresh := Characters.build("demon", main.outfits["demon"], 1.7)
		var mine: Array = p.visual_root.get_children().filter(func(c): return not c.is_queued_for_deletion())
		check(made_of(theirs(ben)) == made_of(fresh), "...the others see it")
		check(mine.size() == 1 and made_of(mine[0]) == made_of(fresh), "...and it is on your own body")
		fresh.free()
		p.toggle_view()
	p.global_position = was
	await pause(0.3)


# ---- Invisibility while flying ----
func _vanishing(ben: Guest) -> void:
	var p = main.player
	p.test_input = {"fly": true}
	var r = ben.net.remotes[net.my_eid]
	await wait_for(func(): return r._flames != null and r._flames.emitting and r._wings.on)
	check(r._flames != null and r._flames.emitting and r._wings.on, "a demon flying: the others see fire and hear wings")
	main.give_powerup(1, "vanish", p.global_position)
	await wait_for(func(): return r._vanished)
	await pause(0.4)
	check(r._vanished and p.flying and not r._flames.emitting and not r._wings.on, "...it turns invisible, still flying: no fire and no wings left behind")
	await wait_for(func(): return not r._wings._loop_player.playing and r._flames.get_meta("fx")._alive == 0, 4.0)
	check(not r._wings._loop_player.playing and r._flames.get_meta("fx")._alive == 0, "...the last of both has died away")
	p.vanish_time = 0.0
	net.peers[1]["vanish_until"] = 0.0
	await wait_for(func(): return not r._vanished and r._flames.emitting)
	check(not r._vanished and r._flames.emitting and r._wings.on, "...and both are back with the demon")
	p.test_input = {}
	await pause(0.5)

	# raised Custom rules
	var was: Dictionary = GameRules.current.duplicate()
	for x in [1.0, 3.0]:
		GameRules.current["vanish_time"] = x
		GameRules.current["fire_linger"] = x
		net.set_vanished(1, PowerUps.vanish_time())
		ben.player.burning = 0.0
		net.burn_player(ben.id, Skills.fire_linger() * 2.0)
		await wait_for(func(): return r._vanished and ben.player.burning > 0.0)
		check(r._vanish_left > PowerUps.vanish_time() - 1.0 and ben.player.burning == Skills.fire_linger() * 2.0,
				"rules at x%d: gone for %.1f s and burning for %.1f s on a joined player's screen too (%.1f, %.1f)" % [x, PowerUps.vanish_time(), Skills.fire_linger() * 2.0, r._vanish_left, ben.player.burning])
		net.peers[1]["vanish_until"] = 0.0
		await wait_for(func(): return not r._vanished)
	ben.net.s_vanish(net.my_eid, 1e9)
	ben.net.s_burn(1e9)
	check(r._vanish_left < 30.0 and ben.player.burning < 30.0, "...and a made-up time is still cut short")
	GameRules.current = was
	await wait_for(func(): return not r._vanished)


# ---- somebody who joins mid-round ----
func _late() -> void:
	var p = main.player
	p.force_possess(OVEN)
	await pause(0.3)
	p.try_animate()
	main.powerups._drop("angel", "sense", Vector3(3, 0, 3))
	main.powerups._drop("demon", "heal", Vector3(-3, 0, 3))
	await pause(1.2)
	var zoe: Guest = await join("Zoe")
	var told := func() -> Array: return zoe.shown.filter(func(s): return s[0] == "powerup").map(func(s): return s[1][1])
	await wait_for(func(): return not told.call().is_empty() and theirs(zoe) != null, 4.0)
	await pause(0.5)
	check(net.peers[zoe.id]["role"] == "angel" and told.call() == ["sense"], "a late angel is shown the angels' power-up lying there, and not the demons' (%s)" % str(told.call()))
	check(theirs(zoe) != null and same(mine(), theirs(zoe)), "...and the oven stands open for them too")
	# (one that drops in that first second is told both ways: one on the screen)
	var before: int = main.powerups.items.size()
	main.powerups.show_item(990001, "sense", Vector3(4, 0, 4))
	var first = main.powerups.items[990001]
	main.powerups.show_item(990001, "sense", Vector3(4, 0, 4))
	check(main.powerups.items.size() == before + 1 and main.powerups.items[990001] == first, "told of the same one twice: one power-up")
	main.powerups.hide_item(990001, false)


# ---- Build together: a guest deletes a group ----
func _building(ben: Guest) -> void:
	net.host_stop_round()
	await pause(0.3)
	net.start_building()
	await wait_for(func(): return ben.editor != null)
	net.build_set_can(ben.id, true)
	var ed = main.editor
	var many := []
	for i in 300:
		many.append({"o": "put", "id": "t%d" % i, "p": {"id": "t%d" % i, "type": "block", "pos": [i % 20 - 10.0, 0.5, i / 20 - 7.0], "size": [0.5, 0.5, 0.5]}})
	ed.apply_remote(many)
	check(ed.index_of("t0") >= 0 and ed.index_of("t299") >= 0, "(300 blocks on the map)")
	var t := Time.get_ticks_usec()
	ed._rebuild_all()
	var one := (Time.get_ticks_usec() - t) / 1000.0
	var ops := []
	for i in range(100, 140):
		ops.append({"o": "del", "id": "t%d" % i})
	ben.net.c_build_ops.rpc_id(1, JSON.stringify(ops))
	var longest := 0.0
	var until := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < until and ed.index_of("t139") >= 0:
		t = Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - t) / 1000.0)
	print("      (redrawing the map once: %.0f ms; the longest frame as a guest deleted 40 pieces: %.0f ms)" % [one, longest])
	check(ed.index_of("t100") < 0 and ed.index_of("t139") < 0 and longest < one * 6.0 + 50.0, "a guest deletes a group of 40: the host redraws the map once")
	check(ed.nodes.size() == ed.map["pieces"].size() and ed.nodes[ed.index_of("t200")].position.distance_to(MapData.vec(ed.map["pieces"][ed.index_of("t200")]["pos"])) < 1.0, "...and every piece left is where it was")
	# each edit is still checked against the ones before it
	var start := ""
	for q in ed.map["pieces"]:
		if q["type"] == "demon_spawn":
			start = q["id"]
	net.build_claims[1] = "t5"
	ben.editor.got.clear()
	var shrine := func(id: String) -> Dictionary: return {"o": "put", "id": id, "p": {"id": id, "type": "shrine", "pos": [0, 0, 0]}}
	for q in ed.map["pieces"].duplicate():
		if q["type"] == "shrine":
			ed.apply_remote([{"o": "del", "id": q["id"]}])
	ben.net.c_build_ops.rpc_id(1, JSON.stringify([{"o": "del", "id": "t6"}, {"o": "del", "id": "t5"}, {"o": "del", "id": start}, shrine.call("s1"), shrine.call("s2"),
			{"o": "del", "id": "s1"}, shrine.call("s3"), "nonsense"]))
	await wait_for(func(): return ed.index_of("s3") >= 0 and not ben.editor.got.is_empty())
	check(ed.index_of("t6") < 0 and ed.index_of("t5") >= 0 and ed.index_of(start) >= 0 and ed.index_of("s1") < 0 and ed.index_of("s2") < 0 and ed.index_of("s3") >= 0,
			"somebody else's piece, a start and a second shrine are still refused, one shrine after the other isn't")
	var put_right: Array = ben.editor.got.map(func(o): return "%s %s" % [o["o"], o["id"]])
	check(put_right == ["put t5", "put " + start, "del s2"], "...and the guest is told how those are (%s)" % str(put_right))
	net.build_claims.clear()


# ---- a crashed player's place on disk (tests/test_comeback.sh plays it with whole copies of the game) ----
func _places() -> void:
	for f in Comeback._files():
		DirAccess.remove_absolute(Comeback.DIR.path_join(f))
	var one := "0123456789abcdef".repeat(2)
	var two := "fedcba9876543210".repeat(2)
	var first := Comeback.new()
	first.game = "K7RMX"
	first.keep(one)
	var second := Comeback.new()
	second.game = "K7RMX"
	check(Comeback._files().size() == 1 and second.left_behind() == [], "a second copy of the game, with the first still running: the first's place is left alone")
	first.let_go()   # (what a crash does)
	check(second.left_behind() == [one], "the first has crashed: its place can be had")
	second.game = "Q2WXY"
	check(second.left_behind() == [], "...in that game only: another is told nothing")
	second.game = "K7RMX"
	second.keep(two, one)
	check(Comeback._files().size() == 1 and Comeback.new().left_behind() == [], "...and once: the new secret takes the old one's place")
	second.forget()
	check(Comeback._files().is_empty(), "leaving on purpose keeps nothing")
	for bad in ["", "../../x", "zz", "a".repeat(100)]:
		first.keep(bad)
	check(Comeback._files().is_empty(), "nonsense for a secret isn't kept")
	first.let_go()


# This guest's game dies: no goodbye, nothing more from it, and the port that says it's running is let go.
var _dead := []

func crash(g: Guest) -> void:
	_dead.append(g.multiplayer)   # (kept, or its connection would say goodbye as it goes)
	g.net.set_process(false)
	set_multiplayer(null, g.get_parent().get_path())
	g.net._my_place.let_go()
	guests.erase(g)


# A secret on disk as a crashed game leaves it.
func left_on_disk(secret: String) -> void:
	var c := Comeback.new()
	c.game = "127.0.0.1:%d" % port
	c.keep(secret)
	c.let_go()


func by_name(who: String) -> int:
	for id in net.peers:
		if net.peers[id]["name"] == who:
			return id
	return 0


func names() -> Array:
	return net.peers.values().map(func(r): return r["name"])


# Somebody comes in who may be put back in a place there already is (join() waits for one more player).
func come(who: String) -> Guest:
	var g := new_guest()
	var had: Array = net.peers.keys()
	g.net.join("127.0.0.1", port, who)
	await wait_for(func(): return net.peers.keys().any(func(id): return not id in had), 12.0)
	for id in net.peers:
		if not id in had:
			g.id = id
	await wait_for(func(): return net._loaders() == 0)
	await pause(0.3)
	return g


# ---- a crashed player takes their own place back, nobody else does ----
func _comebacks(ben: Guest, cal: Guest) -> void:
	var rec: Dictionary = net.peers[cal.id]
	var at: Vector3 = rec["pos"]
	for i in 8:
		cal.net.c_state.rpc_id(1, at, 1.2, OVEN, false, false, Transform3D.IDENTITY, NetGame.tick_time())
		await pause(0.04)
	cal.net.on_local_animate(1)
	await pause(0.3)
	rec["hp"] = 0.4
	rec["hatred"] = 35.0
	rec["xp_catches"] = 2
	rec["skill_ready"] = {"possess": net.now() + 60.0}
	var order := names()
	var eid: int = rec["eid"]
	var bens_cal = ben.net.remotes[eid]
	var secret: String = rec["secret"]
	check(secret.length() == 32 and net.peers.values().map(func(r): return r.get("secret", "")).count(secret) == 1, "(each player has a secret of their own)")

	left_on_disk("00112233445566778899aabbccddeeff")
	var eve: Guest = await come("Cal")
	check(net.peers[eve.id]["name"] == "Cal2" and net.peers[eve.id]["role"] == "angel" and eve.back.is_empty(), "a wrong secret, and the right name: an ordinary join")
	await leave(eve)
	for f in Comeback._files():
		if Comeback._read(f)[1].begins_with("0011"):
			DirAccess.remove_absolute(Comeback.DIR.path_join(f))
	left_on_disk(net.peers[ben.id]["secret"])
	var ben_id := ben.id
	eve = await come("Eve")
	check(net.peers[eve.id]["name"] == "Eve" and net.peers.has(ben_id) and net.peers[ben_id]["name"] == "Ben" and ben.told == "", "the secret of somebody who is still playing: an ordinary join, and they play on")
	await leave(eve)

	crash(cal)
	var t := Time.get_ticks_msec()
	var again: Guest = await come("Somebody")
	var took := (Time.get_ticks_msec() - t) / 1000.0
	check(names() == order and net.peers.has(again.id) and not net.peers.has(cal.id), "Cal's game crashes and comes back with his secret: he is Cal again, in the same order of names (after %.1f s)" % took)
	check(net.peers[again.id] == rec and rec["eid"] == eid and rec["role"] == "demon" and rec["form"] == OVEN and rec["xp_catches"] == 2, "...with all the host knew of him")
	var b: Dictionary = again.back
	check(b.get("form") == OVEN and b.get("pressed") == 1 and is_equal_approx(b.get("health", 0.0), 0.4) and absf(b.get("hatred", 0.0) - 35.0) < 10.0 and b["waits"].get("possess", 0.0) > 30.0
			and absf(b["yaw"] - 1.2) < 0.01, "...and his game is told how he was")
	check(ben.net.remotes.get(eid) == bens_cal and is_instance_valid(bens_cal) and bens_cal.form == OVEN, "the others' games: the same body in the same shape")
	check(rec["secret"] != secret and net._owner_of(secret) == 0, "his secret was good once: he has a new one")
	for i in 40:
		again.net.c_state.rpc_id(1, at + Vector3(minf(0.1 * i, 0.8), 0, 0), 1.2, OVEN, false, false, Transform3D.IDENTITY, NetGame.tick_time())
		await pause(0.05)
		if rec["pos"].distance_to(at) > 0.7:
			break
	check(rec["pos"].distance_to(at) > 0.7 and net.cheat_log.is_empty(), "...and he plays on (%s)" % str(net.cheat_log))

	# his game stands still (Dec 26: one hung in the air for 43 s, a target nobody was behind)
	left_on_disk(rec["secret"])
	crash(again)
	var step := StaticBody3D.new()
	var its := CollisionShape3D.new()
	its.shape = BoxShape3D.new()
	its.shape.size = Vector3(2, 1, 2)
	step.add_child(its)
	net.main.round_root.add_child(step)
	step.global_position = at + Vector3(0, 7.5, 0)
	await pause(0.1)
	for over: float in [0.15, PropLib.dims(OVEN).x * 0.5 + 0.2]:
		net._place(rec, at + Vector3(1.0 + over, 8.0, 0))
		rec["yaw"] = 0.0
		rec["pose"] = Transform3D.IDENTITY
		rec["heard_at"] = net.now() - net.QUIET_FOR - 0.5
		rec["last_time"] = rec["heard_at"]
		rec.erase("set_down")
		net._tick_silent()
		check(rec.has("set_down") and (absf(rec["pos"].y - at.y - 8.0) < 0.01) == (over < 0.3), "as the oven he is, his middle %.2f m past the edge of a step, he %s (%.1f m)" % [over, "stays there, as the oven would" if over < 0.3 else "is set down: nothing holds him", rec["pos"].y - at.y])
	step.free()
	rec.erase("set_down")
	net._place(rec, at + Vector3.UP * 6.0)
	rec["heard_at"] = net.now() - net.QUIET_FOR - 0.5
	rec["last_time"] = rec["heard_at"]
	await pause(0.3)
	check(net.peers.has(again.id) and rec["pos"].y < at.y + 1.0, "Cal's game stands still up in the air: after %.1f s he is down on something (%.1f m)" % [net.QUIET_FOR + 0.5, rec["pos"].y - at.y])
	rec["heard_at"] = net.now() - net.LET_GO_AFTER - 0.5
	rec["last_time"] = rec["heard_at"]
	await pause(0.5)
	check(not net.peers.has(again.id) and not ben.net.remotes.has(eid) and net.phase == "hunting", "...after %.1f s the round goes on without him, and nobody sees him any more" % (net.LET_GO_AFTER + 0.5))
	again = await come("Cal")
	check(net.peers.has(again.id) and net.peers[again.id] == rec and rec["role"] == "demon" and ben.net.remotes.has(rec["eid"]) and not again.back.is_empty(), "...and when he joins again he is who he was")

	# a kicked player's secret is worth nothing
	secret = rec["secret"]
	net.kick(again.id, "Out.")
	await wait_for(func(): return not net.peers.has(again.id))
	guests.erase(again)
	left_on_disk(secret)
	again = await come("Cal")
	check(net.peers[again.id]["role"] == "angel" and again.back.is_empty(), "kicked: no place to come back to")
	# between rounds: the name, and what the last round paid
	crash(again)
	await pause(4.5)
	check(net._silent(again.id), "(not heard from for four seconds)")
	rec_of("Cal")["xp_from"] = net._xp_t0   # (there all along)
	net._end_round("Test over.")
	check(rec_of("Cal").has("owed"), "the round ends without him...")
	again = await come("Cal")
	check(net.peers[again.id]["name"] == "Cal" and not rec_of("Cal").has("owed") and again.back.is_empty(), "...he comes back: Cal, not Cal2, and gets what it paid")
	net.host_stop_round()
	await pause(0.3)


func rec_of(who: String) -> Dictionary:
	return net.peers.get(by_name(who), {})


# ---- the last demon goes, or the last angel ----
func _last_demon() -> void:
	for side in ["demon", "angel"]:
		await _last_of(side)


func _last_of(side: String) -> void:
	for how in ["lost", "left", "kicked"]:
		while net.peers.size() < 4:
			await join("Dan")
		var dan: Guest = guests[-1]
		var who: String = net.peers[dan.id]["name"]
		var roles := {}
		for n in names():
			roles[n] = side if n == who else ("angel" if side == "demon" else "demon")
		net.forced_roles = roles
		net.start_round()
		await pause(0.3)
		if how == "kicked":
			net.kick(dan.id, "Out.")
			guests.erase(dan)
		else:
			if how == "lost":
				net.peers[dan.id]["heard_at"] = net.now() - 31.0   # (what it takes to be given up on)
			dan.net.leave()
			guests.erase(dan)
		await wait_for(func(): return net.phase == "ended", 4.0)
		var said: String = main.center_label.text.split("\n")[0]
		var want: String = {"lost": "The last %s lost their connection. Nobody wins this one." % side,
				"left": "The last demon left. Angels win!" if side == "demon" else "All the angels left. Demons win!",
				"kicked": "The last %s was kicked. Nobody wins this one." % side}[how]
		check(said == want and net._nobody_won == (how != "left"), "the last %s %s: \"%s\"" % [side, how, said])
		net.host_stop_round()
		await pause(0.3)
