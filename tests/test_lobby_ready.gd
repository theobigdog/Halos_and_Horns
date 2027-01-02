# Between rounds (Ted, Dec 21): the next round starting by itself (net_game.gd _tick_next_round, next_round.gd), a random
# saved look each round (main.gd _pick_look), and what is left written on the play screen. The host is the real game; the
# guests are the real net_game.gd over ENet on this computer, each under a stand-in for main.gd.
#   godot --headless -s res://tests/test_lobby_ready.gd [-- --port=7861]
# tests/test_next_round.sh plays it with three whole copies of the game.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const MapData = preload("res://scripts/map_data.gd")
const Terrain = preload("res://scripts/terrain.gd")

# As much of main.gd as a guest's net_game.gd needs.
class Guest extends Node3D:
	enum State { LOBBY, HIDING, HUNTING, ENDED }
	var state := State.LOBBY
	var game_build := 0
	var game_version := "dev"
	var loadout := {"angel": ["dash", "cherub"], "demon": ["possess", "fly"]}
	func skills_now() -> Dictionary: return loadout
	var map_data := {}
	var outfits := {"angel": {}, "demon": {}}
	var net
	var told := []            # every online_next_round
	var rounds := 0
	func worn_outfits() -> Dictionary: return outfits
	func in_online_round() -> bool: return false
	func map_pending() -> bool: return false
	func take_map(m, _text, then) -> void:
		map_data = m
		then.call()
	func online_next_round(kind, seconds, names, loading) -> void: told.append([kind, seconds, names, loading])
	func online_vote_open(_c, _n) -> void: pass
	func online_vote_count(_n) -> void: pass
	func online_vote_done(_c, _e, _n) -> void: pass
	func online_round_start(_s, _r, _p, _ph, _t) -> void: rounds += 1
	func online_lobby(_n, _p) -> void: pass
	func online_scoreboard(_r) -> void: pass
	func online_phase(_p, _s) -> void: pass
	func online_count(_n) -> void: pass
	func online_round_end(_m) -> void: pass
	func online_back_to_lobby() -> void: pass
	func online_disconnected(_m) -> void: pass
	func house_told(_d) -> void: pass
	func ask_password(_wrong) -> void: pass
	func set_bonuses_changed(_l) -> void: pass
	func announce(_t) -> void: pass
	func fx(_k, _a) -> void: pass
	func apply_prop_state(_a, _b) -> void: pass
	class Body:
		func teleport_to(_to) -> void: pass
	var player := Body.new()   # (the angels are lifted into the sky as the hunt begins)

var failures := 0
var port := 7861
var main
var net
var guests := []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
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


func join(who: String) -> Guest:
	var top := Node.new()
	top.name = "G%d_%d" % [guests.size(), Time.get_ticks_msec()]
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	var g := Guest.new()
	g.name = main.name
	g.game_build = main.game_build
	g.visible = false
	top.add_child(g)
	g.net = NetGame.new()
	g.net.name = "Net"
	g.net.main = g
	g.add_child(g.net)
	g.net.set_physics_process(false)   # (nobody walking about)
	guests.append(g)
	var had: int = net.peers.size()
	g.net.join("127.0.0.1", port, who)
	await wait_for(func(): return net.peers.size() == had + 1 and net._loaders() == 0)
	return g


func leave(g: Guest) -> void:
	var had: int = net.peers.size()
	g.net.leave()
	guests.erase(g)
	await wait_for(func(): return net.peers.size() == had - 1)
	g.get_parent().queue_free()


func kind() -> int:
	return main.next_round.kind


# What every guest was told last, or null if they weren't all told the same.
func all_told():
	var last = null
	for g in guests:
		if g.told.is_empty():
			return null
		var t: Array = [g.told[-1][0], g.told[-1][2], g.told[-1][3]]
		if last != null and t != last:
			return null
		last = t
	return last


func _run() -> void:
	main._save_settings()
	main.join_port = str(port)
	main.my_name = "Abe"
	main.next_map_how = main.MapVote.PICK   # (no vote in between: test_map_vote.gd has that)
	main._on_host_pressed()
	net = main.net
	net.hide_time = 600.0
	main._times_given = true
	await _timer()
	await _screen()
	await _start()
	await _looks()
	await _pings()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


# Everybody's ping, for the host's log (net_game.gd _note_pings).
func _pings() -> void:
	var rec := {"name": "Ben", "pings": [4, 1000, 180, 400]}
	check(net._pings_said(rec) == "Ben 250 ms (180 to 400)" and net._pings_said(rec) == "", "pings: the average, the lowest and the highest, said once")


func _timer() -> void:
	check(net.auto_next and net.auto_secs == 30.0, "the next round starts by itself by default, after 30 s")
	var ben: Guest = await join("Ben")
	var cal: Guest = await join("Cal")
	await pause(0.3)
	check(net.peers.size() == 3 and kind() == 0 and cal.told.is_empty(), "three players in a fresh lobby: no countdown")
	ben.net.send_ready(true)
	await pause(0.3)
	check(not net.peers.values().any(func(r): return r.get("ready", false)), "...and nothing to be ready for")

	net._note_pings()
	check(not net.peers.values().any(func(r): return r.has("pings")), "no pings are kept in the lobby")
	net.start_round()
	await pause(0.2)
	check(net.phase == "hiding" and kind() == 0, "none during a round")
	net._note_pings()
	var kept: Array = net.peers.values().filter(func(r): return r.has("pings")).map(func(r): return r["name"])
	kept.sort()
	check(kept == ["Ben", "Cal"], "in a round every guest's ping is kept, and not the host's (%s)" % ", ".join(kept))
	net.host_stop_round()
	check(not net.peers.values().any(func(r): return r.has("pings")), "...and written out when the round is stopped: the next one starts afresh")
	await wait_for(func(): return kind() == 1)
	var left: float = main.next_round.seconds_left()
	check(kind() == 1 and left > 28.0 and left <= 30.0, "a round over, three in the lobby: the countdown starts (%.1f s)" % left)
	await wait_for(func(): return all_told() == [1, [], 0])
	check(all_told() == [1, [], 0] and absf(cal.told[-1][1] - 30.0) < 1.0, "...on every guest's screen too")
	check(main.menus.shows("lobby") and lobby_button("Ready") != null, "the host has the Ready button in the lobby")

	# ready / not ready
	ben.net.send_ready(true)
	await wait_for(func(): return all_told() == [1, ["Ben"], 0])
	check(all_told() == [1, ["Ben"], 0] and "Ben" in main.next_round.ready_names and ticked("Ben") and not ticked("Cal"), "Ben is ready: everybody sees it")
	ben.net.c_ready.rpc_id(1, "yes please")
	ben.net.c_ready.rpc_id(1, 0)
	await pause(0.4)
	check(net.peers.values().filter(func(r): return r.get("ready", false)).size() == 1, "anything but yes or no is ignored")
	var before: int = cal.told.size()
	for i in 41:
		ben.net.send_ready(i % 2 == 1)
	await pause(0.5)
	check(cal.told.size() - before <= 2, "forty clicks at once: %d message(s) go out" % (cal.told.size() - before))
	await pause(0.3)
	ben.net.send_ready(true)
	main.next_round.press()
	await wait_for(func(): return "Abe" in main.next_round.ready_names and "Ben" in main.next_round.ready_names)
	check(net.phase == "lobby" and main.next_round.is_ready_now() and lobby_button("Ready \u2713") != null, "the host's own button works, and two of three ready starts nothing")
	await pause(0.35)
	main.next_round.press()
	await wait_for(func(): return not "Abe" in main.next_round.ready_names)
	check(not main.next_round.is_ready_now(), "...and takes it back")

	# someone new; someone gone
	var at: float = net._next_at
	var dee: Guest = await join("Dee")
	await wait_for(func(): return all_told() == [1, ["Ben"], 0])
	check(net._next_at > at + 0.2 and dee.told[-1][0] == 1 and dee.told[-1][1] > 28.0 and cal.told.any(func(t): return t[0] == 2),
			"a newcomer: held while their map loads, then the whole time again, and they see it")
	at = net._next_at
	await leave(dee)
	await pause(0.2)
	check(net._next_at == at and kind() == 1, "they leave: the clock goes on")
	await leave(cal)
	await wait_for(func(): return kind() == 0 and all_told() == [0, [], 0])
	check(kind() == 0 and all_told() == [0, [], 0] and net._next_at == 0.0, "down to two: it stops, for everybody")
	cal = await join("Cal")
	await wait_for(func(): return kind() == 1)
	check(kind() == 1 and main.next_round.seconds_left() > 28.0 and main.next_round.ready_names.is_empty(), "three again: from the start, and nobody ready")

	# a map still loading
	var cal_id := 0
	for id in net.peers:
		if net.peers[id]["name"] == "Cal":
			cal_id = id
	net.peers[cal_id]["loading"] = true
	net.peers[cal_id]["loading_since"] = net.now()
	await wait_for(func(): return all_told() == [2, [], 1])
	check(all_told() == [2, [], 1] and net._next_at == 0.0, "somebody's map still loading: held, and everybody is told why")
	net.peers[cal_id]["loading"] = false
	await wait_for(func(): return kind() == 1)
	check(main.next_round.seconds_left() > 28.0, "...then the whole time")

	# the host's switch and seconds
	rule("auto_secs", 45)
	await wait_for(func(): return main.next_round.seconds_left() > 40.0)
	check(net.auto_secs == 45.0 and main.next_round.seconds_left() > 43.0, "the host picks 45 s: counting again from there")
	rule("auto_next", false)
	await wait_for(func(): return kind() == 0)
	check(kind() == 0 and not net.auto_next, "switched off: no countdown")
	main._load_settings()
	check(not main.auto_next and main.auto_secs == 45, "...and both are remembered")
	rule("auto_next", true)
	net.set_next_round(true, 3.0)
	check(net.auto_secs == NetGame.NEXT_SECS_MIN, "never shorter than %d s" % NetGame.NEXT_SECS_MIN)
	await wait_for(func(): return kind() == 1)

	# everybody ready: at once
	await pause(0.35)
	ben.net.send_ready(true)
	cal.net.send_ready(true)
	main.next_round.press()
	var early: bool = await wait_for(func(): return net.phase == "hiding", 4.0)
	await wait_for(func(): return ben.rounds == 2 and cal.rounds == 1)   # (this Cal wasn't there for the first)
	check(early and ben.rounds == 2 and cal.rounds == 1, "everybody ready: the round starts right away, for everybody")
	check(net.hide_time == 600.0 and not net.peers.values().any(func(r): return r.get("ready", false)), "...and nobody is ready for the one after")

	# the time runs out, with the host in the Wardrobe (no button leads there from the lobby since Dec 28; were it open, it shuts)
	net.host_stop_round()
	await wait_for(func(): return kind() == 1)
	check(main.menus.button("Wardrobe") == null and not "Wardrobe" in main.menus.words(), "the lobby has no way to the Wardrobe")
	main.menus.go("wardrobe")
	await pause(0.1)
	check(main.next_round.visible and "Next round in" in main.next_round._line.text and main.next_round.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"another page open over the lobby: one line says so (%s)" % main.next_round._line.text)
	var over: Control = main.menu_pages["wardrobe"].shown
	net._next_at = net.now() + 0.5
	var started: bool = await wait_for(func(): return net.phase == "hiding", 4.0)
	await pause(0.1)
	check(started and main.state == main.State.HIDING and main.menu_pages["wardrobe"].shown == null and not is_instance_valid(over) and not main.next_round.visible and main._outfits_at_open.is_empty(),
			"the time is up: the round starts, and the Wardrobe is shut")
	check(not main.menus.shows("lobby") and main.menus.base == "", "...with no menu over the round")

	# not after these
	net.solo_round = true
	net.host_stop_round()
	await pause(0.2)
	check(net.phase == "lobby" and kind() == 0, "not after a round alone")
	net.solo_round = false
	net.start_round()
	net.test_round = true
	net._back_to_lobby()
	net.test_round = false
	await pause(0.2)
	check(kind() == 0, "not after a test round from Creative")
	net._after_round = true
	net.phase = "building"
	net._tick_next_round()
	check(kind() == 0 and net._next_at == 0.0, "not while building together")
	net.phase = "lobby"
	net._after_round = false
	await pause(0.1)


func _screen() -> void:
	main._room_code = "K7RMX"
	await pause(0.1)
	check(not main.room_label.visible and not main.controls_label.visible, "lobby: no small room code (the big one is there), no key hints")
	var icons_at: float = main.effect_icons.offset_top
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "angel"}
	net.start_round()
	await pause(0.1)
	check(main.status_label.text.begins_with("Hiding") and not main.controls_label.visible, "a round: no DEMON | and no key hints (%s)" % main.status_label.text)
	check(main.room_label.visible and "K7RMX" in main.room_label.text and main.effect_icons.offset_top == icons_at + 22.0, "...the room code under the ping, the effect icons under that")
	net._end_round("Test over.")
	Keybinds.bind("chat_all", "key:%d" % KEY_Y)
	main.controls_label.visible = false
	await pause(0.1)
	check(main.controls_label.visible and main.controls_label.text == "Y: chat to everyone     Backspace: chat to your team", "the round over: only the chat keys, as they are bound (%s)" % main.controls_label.text)
	main._open_chat(false)
	await pause(0.1)
	check(not main.controls_label.visible, "...gone while you type")
	main._close_chat()
	Keybinds.setup({})
	net.host_stop_round()
	await pause(0.1)
	check(not main.room_label.visible and main.effect_icons.offset_top == icons_at, "back in the lobby: all put back")
	main._room_code = ""
	net.start_round()
	await pause(0.1)
	check(not main.room_label.visible, "no room code (playing by address): nothing shown")
	net.host_stop_round()
	net._after_round = false
	# (everything the hints said is in Settings: every action has its row, and Esc)
	var pages = load("res://scripts/settings_pages.gd")
	var rows: Array = pages.ids().map(func(id): return pages.rows(id)).reduce(func(a, b): return a + b, [])
	check(Keybinds.ACTIONS.all(func(a): return rows.any(func(r): return r.get("key", "") == a[0])) and rows.any(func(r): return r.get("fixed", "") == "Esc")
			and "To fly, hold it" in str(rows), "Settings lists every key, Esc and holding Fly too")


# ---- the start of a round, seen from the host: the map's fingerprint, the seed, the skill panel ----
func _start() -> void:
	var ben: Guest = guests[0]
	net.host_stop_round()
	net.set_next_round(false, 30.0)
	main.load_map(MapData.load_file("res://maps/playground.json"), "res://maps/playground.json")
	net.send_map_to_all()
	await wait_for(func(): return net._loaders() == 0)
	# worked out once for each change of the map, and never an old one
	var right := func() -> bool: return net.map_print() == MapData.fingerprint(main.map_data)
	var real: String = net.map_print()
	net._map_print = "kept"
	check(net.map_print() == "kept" and net.map_print() == "kept", "the map's fingerprint is worked out once, however many ask")
	net._map_print = real
	var packed: Array = net._map_packed
	check(right.call() and ben.map_data.size() > 0 and MapData.fingerprint(ben.map_data) == real and net.peers.values().all(func(r): return r.get("has_map", real) == real), "...and it is the map everybody has")
	main.map_data["pieces"][3]["pos"][0] += 0.25
	check(right.call() and net.map_print() != real and net._map_packed != packed, "one piece moved a little, wherever that was done: a new one")
	main.map_data["terrain"] = {"biome": "meadow", "seed": 3, "step": 2.0, "n": 2, "h": Terrain.pack(PackedFloat32Array([0.0, 0.5, 1.0, 0.0]))}
	check(right.call(), "...new land: too")
	main.map_data["terrain"]["h"] = Terrain.pack(PackedFloat32Array([0.0, 0.5, 1.5, 0.0]))
	check(right.call(), "...the land shaped a little more: too")
	main.load_map(MapData.load_file("res://maps/lava_swamp.json"), "res://maps/lava_swamp.json")
	check(right.call(), "...another map: too")
	net.send_map_to_all()
	await wait_for(func(): return net._loaders() == 0 and MapData.fingerprint(ben.map_data) == net.map_print())
	check(MapData.fingerprint(ben.map_data) == MapData.fingerprint(main.map_data), "...and the guests get it")
	main.load_map(MapData.load_file("res://maps/playground.json"), "res://maps/playground.json")
	net.send_map_to_all()
	await wait_for(func(): return net._loaders() == 0 and MapData.fingerprint(ben.map_data) == net.map_print())

	# the seed picked ahead in the lobby
	net.forced_roles = {"Abe": "angel", "Ben": "angel", "Cal": "demon"}
	var next: Array = main._next_props()
	var s: int = main._next_seed
	net.start_round()
	check(s != 0 and net.round_seed == s and next.slice(0, main.props.size()).map(func(p): return p[0]) == main.props.map(func(p): return p.get_meta("prop_type")),
			"the round starts with the seed its props were made ahead for")
	await pause(0.2)

	# an angel still picking skills as the hunt starts
	main.player.global_position = main.SHRINE_POS + Vector3(12, 0.2, 0)
	main._try_open_shrine()
	var had: Array = main.loadout["angel"].duplicate()
	var other := "vacuum" if not "vacuum" in had else "cherub"
	main._on_shrine_pick(0, other)
	net.cheat_log.clear()
	check(main.shrine_panel.visible and main.waiting_angel() and not other in had, "(the host waits as an angel, a skill picked and not Done)")
	net._set_phase("hunting", 600.0)
	await pause(0.2)
	ben.net.shrine_swap([other, "dash"])   # (his Done, on its way as the hunt started)
	await pause(0.3)
	check(not main.shrine_panel.visible and main.loadout["angel"][0] == other and net.peers[1]["loadout"]["angel"] == main.loadout["angel"] and main.player.loadout["angel"] == main.loadout["angel"],
			"the hunt starts: the pick is theirs, on their screen and for the host (%s)" % "+".join(net.peers[1]["loadout"]["angel"]))
	var bens: Dictionary = net.peers.values().filter(func(r): return r["name"] == "Ben")[0]
	check(bens["loadout"]["angel"] == [other, "dash"] and net.cheat_log.is_empty(), "...a guest's, a moment late, too, and nobody is a cheat for it %s" % [net.cheat_log])
	ben.net.shrine_swap(["cherub", "leap"])
	await pause(0.3)
	check(bens["loadout"]["angel"] == [other, "dash"], "...but only the once")
	net.host_stop_round()
	await pause(0.2)

	# ...and one caught halfway through changing their two skills round
	net.start_round()
	await pause(0.2)
	main.player.global_position = main.SHRINE_POS + Vector3(12, 0.2, 0)
	main._try_open_shrine()
	var two: Array = main.loadout["angel"].duplicate()
	main._on_shrine_pick(0, two[1])
	check(main._shrine_pick == [two[1], ""], "(the second is in the first's place, the first not picked again yet)")
	net._set_phase("hunting", 600.0)
	await pause(0.3)
	check(main.loadout["angel"] == [two[1], two[0]], "nobody hunts with one skill for it (%s)" % "+".join(main.loadout["angel"]))
	net.host_stop_round()
	await pause(0.2)

	# the panel open over a restart in one go, on the other side
	net.start_round()
	await pause(0.2)
	main._try_open_shrine()
	main._on_shrine_pick(0, "cherub")
	var kept: Dictionary = main.loadout.duplicate(true)
	net._back_to_lobby()
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "angel"}
	net.start_round()
	await pause(0.3)
	check(main.role == "demon" and not main.shrine_panel.visible and main.loadout == kept, "started again on the other side with the panel open: it is shut, and both sides keep their skills")
	# caught with it open
	main.player.global_position = main.SHRINE_POS + Vector3(1, 0.2, 0)
	await pause(0.1)
	main.player.global_position = main.SHRINE_POS + Vector3(1, 0.2, 0)   # (again: somebody else stands there, and we slide off their head, on a busy PC out of reach)
	main._try_open_shrine()
	check(main.shrine_panel.visible, "(a demon at the shrine)")
	main.online_you_were_caught(main.ANGEL_SPAWN)
	await pause(0.1)
	check(not main.shrine_panel.visible, "...caught there: shut")
	# still watching the blast that got them as the round is stopped
	main.player.linger(main.player.pivot.global_transform, 0.5, 5.0)
	net.host_stop_round()
	await pause(0.8)
	check(main.player.frozen and main.player.linger_left <= 0.0 and not main.player.pivot.top_level, "the round stopped while they watch a blast: nobody walks about in the lobby")
	net.forced_roles = {}


func _looks() -> void:
	# a new player, with the two starter sets everyone is dealt
	Unlocks.force_all = false
	load("res://scripts/progress.gd").reset_memory()
	Unlocks.deal_starters()
	main.set_outfits({})
	var locked := {}
	for m in Characters.matching_sets("demon"):
		if not Unlocks.look_owned(m[1], "demon"):
			locked = Characters.clean_outfit(m[1], "demon")
	var open := [Characters.clean_outfit(Unlocks.home_outfit("demon"), "demon")]
	for slot in ["crown", "head"]:   # (the same with no horns; the other starter set's)
		for c in Characters.options(slot, "demon"):
			var o := Characters.clean_outfit(Characters.with_body(open[0], slot, c[0], "demon"), "demon")
			if open.size() < (2 if slot == "crown" else 3) and not o in open and Characters.own_outfit(o, "demon") == o:
				open.append(o)
	check(open.size() == 3 and not locked.is_empty(), "(three looks a new player can wear, and one they can't)")
	var chosen: Dictionary = main.outfits.duplicate(true)
	main.wardrobe_presets = []
	check(main._pick_look("demon") == null, "off by default: nothing is picked")
	main.shuffle_looks["demon"] = true
	check(main._pick_look("demon") == null and main.worn_outfits() == chosen, "on with nothing saved: what you wear now")
	main.wardrobe_presets = [{"name": "Look 9", "team": "demon", "outfit": locked}]
	check(main._pick_look("demon") == null, "a look with pieces you don't own is never picked")
	for i in open.size():
		main.wardrobe_presets.append({"name": "Look %d" % i, "team": "demon", "outfit": open[i]})
	main.wardrobe_presets.append({"name": "Look 0", "team": "angel", "outfit": Characters.default_outfit("angel")})
	var seen := {}
	var twice := false
	var last = null
	var good := true
	seed(77)
	var want := randi()
	seed(77)
	for i in 60:
		var o = main._pick_look("demon")
		twice = twice or o == last
		good = good and o in open
		seen[JSON.stringify(o)] = true
		last = o
	check(randi() == want, "picking never touches the game's own random numbers (seeded layouts)")
	check(good and not twice and seen.size() == open.size() and open.size() == 3, "sixty picks from %d looks: every one comes up, never twice running, never the locked one" % seen.size())
	check(main._pick_look("angel") == null, "the angels' switch is its own")

	# in the lobby, out to the host's records (and so to everybody's builder) before the round; same all round long
	main._looks_worn = true
	net.start_round()
	net.host_stop_round()
	var a: Dictionary = net.peers[1]["outfits"]["demon"]
	check(a in open and main.player.outfits["demon"] == a and main.outfits == chosen, "back in the lobby: the coming round's look is picked and sent, and your own outfit is still yours")
	var sig: String = net._prebuilt_sig
	net.start_round()
	await pause(0.1)
	check(net._looks()[net.my_eid] == a and net.peers[1]["outfits"]["demon"] == a and net._prebuilt_sig == sig, "the round is played in it, and nothing new is sent once it's on")
	net.host_stop_round()
	var b: Dictionary = net.peers[1]["outfits"]["demon"]
	check(b in open and b != a, "the next round: another")
	main._save_settings()
	main._load_settings()
	check(main.outfits == chosen and main.shuffle_looks == {"angel": false, "demon": true}, "saved: the switch, and the outfit you chose, not the picked one")
	# the switch in the Wardrobe
	main.menus.go("wardrobe")
	main.menu_pages["wardrobe"].shown._set_team("demon")
	main.menus.press("More...")
	var random: Button = main.menus.find_child("Random", true, false)
	check(random.button_pressed and "3 saved looks" in main.menus.words(), "the Wardrobe's switch shows it, under \"More...\"")
	random.button_pressed = false
	random.pressed.emit()
	main.menus.back()
	main.menus.back()
	check(net.peers[1]["outfits"]["demon"] == chosen["demon"] and main.player.outfits["demon"] == chosen["demon"], "switched off: back in the outfit you chose, and everyone is told")

	# practice: every restart too, the next one made ready during the round
	for g in guests:
		g.net.leave()
	guests.clear()
	await pause(0.2)
	main._show_menu("")
	main.shuffle_looks["demon"] = true
	main.role = "demon"
	main.start_practice()
	var p1: Dictionary = main.player.outfits["demon"]
	var ahead = main._next_looks.get("demon")
	main.start_round()
	check(p1 in open and ahead != p1 and main.player.outfits["demon"] == ahead and main.outfits == chosen, "practice: another look each round, the one made ready during the last")
	main._show_menu("")
	check(main.player.outfits == chosen, "the menu: the outfit you chose")
	Unlocks.force_all = null


# The lobby's button with these words, when it is there to be seen.
func lobby_button(called: String) -> BaseButton:
	main.menus.refresh()
	var b: BaseButton = main.menus.button(called)
	return b if b != null and b.is_visible_in_tree() else null


# Is there a tick beside this name?
func ticked(who: String) -> bool:
	main.menus.refresh()
	for l in main.menus.find_child("People", true, false).get_children():
		var words: Array = l.get_children().filter(func(c): return c is Label).map(func(c): return c.text)
		if who in words:
			return "\u2713" in words
	return false


# One of the host's rules, as its control sets it.
func rule(what: String, v) -> void:
	main.menu_pages["rules"].put(what, v)
