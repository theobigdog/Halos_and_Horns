# What a host may count on (Dec 27): whoever joins Build together changes nothing until the host lets them, the first kick is 30 s and the
# second a ban, while the host is away the others can vote to kick somebody, and nobody saves the host's map unless they are let. One computer, no network: messages are handed to the
# host's net_game.gd as they would arrive (as in test_cheaters.gd). With whole copies of the game: test_visitors_net.sh.
#   godot --headless --fixed-fps 60 -s res://tests/test_host_rules.gd
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const KickVote = preload("res://scripts/kick_vote.gd")
const Moderation = preload("res://scripts/moderation.gd")
const MapData = preload("res://scripts/map_data.gd")

var main: Node
var net: Node
var wire
var failures := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args.duplicate(true)])
		return OK
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1
	var line: MultiplayerPeer = null   # a guest's to the host
	func _get_multiplayer_peer() -> MultiplayerPeer:
		return line


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261227)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await physics_frame
	Moderation.BANS_PATH = "user://bans_test.cfg"
	Moderation.REPORTS_DIR = "user://reports_test"
	Moderation.SafeFile.forget(Moderation.BANS_PATH)
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": [
			{"id": "wall", "type": "block", "pos": [4, 0.5, 4], "size": [1, 1, 1], "locked": true}, {"id": "box", "type": "block", "pos": [8, 0.5, 4], "size": [1, 1, 1]}]}))
	for i in 5:
		await physics_frame
	_setting()
	net = Host.new()
	net.name = "HostNet"
	net.main = main
	net.is_host = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	main.net = net
	main.mode = "online"
	_visitors()
	_kicks()
	_vote_rules()
	_vote_ends()
	await _bar()
	_who_may_save()
	await _the_hosts_list()
	await _every_way()
	await _only_played()
	main.net = null
	net.queue_free()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func who(n: int) -> String:
	return "%032x" % (n + 0xabc00)


# The host (1, P1) and guests 2.. (P2..), all there for a while, in the lobby.
func table(guests: int) -> void:
	net.phase = "lobby"
	for store in [net._sent, net._too_much, net.minions, net.build_can, net._let_build, net._clicked, net._back_at, net._thrown_out, net._out_of_room,
			net._let_save, net._map_nos]:
		store.clear()
	net._built = null
	net.guests_build = false
	net.peers = {}
	for id in range(1, guests + 2):
		net.peers[id] = net._new_record("P%d" % id)
		net.peers[id]["keys"] = [Moderation.key("install", who(id))] if id != 1 else []
	var kv = net.kick_vote
	kv._open = {}
	kv._once.clear()
	kv._gone.clear()
	kv.touched()
	kv.can = false
	wire.sent.clear()


func sent(to: int, method: String) -> Array:
	return wire.sent.filter(func(m): return m[0] == to and m[1] == method)


func hello(id: int, n: int, player_name := "Dee") -> bool:
	net._at_door.erase(id)
	net._told_to_go.erase(id)   # (a new line each time)
	wire.sender = id
	wire.sent.clear()
	net.c_hello(player_name, main.game_build, [], [], {"who": who(n)})
	return net.peers.has(id)


func goes(id: int) -> void:
	net.peers.erase(id)
	net.build_can.erase(id)


# Time goes by, and everybody's game goes on saying it is there.
func later(s: float) -> void:
	net.clock += s
	net._ticked_at = net.clock
	for id in net.peers:
		net.peers[id]["heard_at"] = net.clock
	net.kick_vote.tick()


func says(id: int, ops: Array) -> void:
	net.clock += 2.0
	wire.sender = id
	net.c_build_ops(JSON.stringify(ops))


# ---------------------------------------------------------------- building together

func _setting() -> void:
	for had in [null, true, false]:
		main._settings.set_value("host", "guests_build", had)   # (null takes it out)
		main._load_host_settings()
		main._make_net()
		check(main.net.guests_build == (had == true), "the host's setting %s: whoever joins %s" % ["was never touched" if had == null else "is on" if had else "is off", "may build" if had else "can only look"])
		main.net.free()
		main.net = null
	main._settings.set_value("host", "guests_build", null)
	main._load_host_settings()


func _visitors() -> void:
	table(2)
	net.start_building()
	var ed = main.editor
	check(net.phase == "building" and [2, 3].all(func(id): return sent(id, "s_build_start").size() == 1 and sent(id, "s_build_start")[0][2][1] == false), "Build together: both guests come in as visitors")
	check("P2, P3" in ed.status.text and "View only" in ed.status.text, "...and the host reads who, and where to click (%s)" % ed.status.text)
	var was := JSON.stringify(ed.map)
	var wall: Dictionary = ed.map["pieces"][ed.index_of("wall")].duplicate(true)
	var moved := wall.duplicate(true)
	moved["pos"] = [0, 0.5, 0]
	var loose := wall.duplicate(true)
	loose.erase("locked")
	var tries := {"places a piece": {"o": "put", "id": "new", "p": {"id": "new", "type": "block", "pos": [0, 0.5, 0], "size": [1, 1, 1]}},
			"moves one": {"o": "put", "id": "wall", "p": moved}, "unlocks one": {"o": "put", "id": "wall", "p": loose}, "deletes one": {"o": "del", "id": "box"}}
	var other := {"size": 90, "ground_color": "#ff0000", "sky": "night", "name": "Mine now", "weather": "snow", "wall_color": "#00ff00"}
	for k in MapData.SETTING_KEYS:
		tries["changes the map's %s" % k] = {"o": "set", "k": k, "v": other.get(k, ed.map.get(k))}
	for what: String in tries:
		wire.sent.clear()
		var no: int = net.build_refused
		says(2, [tries[what]])
		check(JSON.stringify(ed.map) == was and net.build_refused == no + 1 and sent(3, "s_build_ops").is_empty() and sent(2, "s_build_ops").size() == 1,
				"a visitor's game %s: the host refuses, nobody hears of it, and the visitor's screen is put right" % what)
	wire.sent.clear()
	net.c_build_claim("box")
	check(not net.build_claims.has(2) and sent(2, "s_build_denied").size() == 1, "a visitor can't hold on to a piece either")
	net.c_build_cam(Vector3(1, 2, 3), Vector2.ZERO)
	check(net.build_cams.get(2, [Vector3.ZERO])[0] == Vector3(1, 2, 3), "...but can look around")
	net.build_can.erase(3)
	says(3, [tries["deletes one"]])
	check(JSON.stringify(ed.map) == was, "somebody the host has said nothing about yet can't change anything")
	net.build_can[3] = false
	# one click
	wire.sent.clear()
	net.build_set_can(2, true)
	check(sent(2, "s_build_can").size() == 1 and sent(2, "s_build_can")[0][2] == [true] and sent(3, "s_build_can").is_empty(), "one click, and that one may build")
	for what in ["unlocks one", "places a piece", "deletes one", "changes the map's sky"]:
		says(2, [tries[what]])
	check(not ed.is_locked(ed.index_of("wall")) and ed.index_of("new") >= 0 and ed.index_of("box") < 0, "...and do what the editor offers, unlocking too")
	says(3, [{"o": "del", "id": "new"}])
	check(ed.index_of("new") >= 0, "...the other one still can't")
	# gone and back
	goes(2)
	check(hello(12, 2, "Other Name") and net.build_can[12] and sent(12, "s_build_start")[0][2][1] == true, "leaves and comes back, under another name too: still allowed")
	check(hello(13, 9) and not net.build_can[13] and "Dee" in ed.status.text, "somebody new: a visitor, and the host reads it")
	net.build_set_can(12, false)
	goes(12)
	net.set_guests_build(true)
	check(net.build_can[3] and net.build_can[13], "the switch: everybody who is here may build")
	check(hello(14, 10, "Eve") and net.build_can[14], "...and whoever joins")
	check(hello(15, 2) and not net.build_can[15], "...but not the one the host made view-only, who left and came back")
	net.set_guests_build(false)
	check(net.build_can[3] and hello(16, 11, "Fay") and not net.build_can[16], "switched off: who may build goes on, who joins only looks")
	# on the visitor's own screen
	ed.hosting = false
	ed.set_can_edit(false)
	ed.set_setting("size", 80)
	check("The host can let you build" in ed.status.text and ed.map["size"] != 80 and not ed._left_panel.visible, "the visitor reads why nothing happens (%s)" % ed.status.text)
	ed.set_can_edit(true)
	check(ed.status.text == "The host let you build." and ed._left_panel.visible, "...and when they are let")
	ed.hosting = true
	net.build_end()


# ---------------------------------------------------------------- kicks

# The Players page's, as they are now.
func _buttons() -> Array:
	if not main.menus.at("players"):
		main.menus.open("lobby")
		main.players_panel.open()
	main.players_panel._shown = ""
	main.players_panel._fill()
	return main.players_panel._rows.find_children("*", "Button", true, false)


func _press(text: String, nth := 0) -> void:
	_buttons().filter(func(b): return b.text == text)[nth].pressed.emit()


# "Kick" beside a name: what the window says that asks first.
func _kick_asks(nth := 0) -> String:
	_press("Kick", nth)
	return main.menus.words() if not main.menus.windows.is_empty() else ""


func _kicks() -> void:
	table(3)
	check(_buttons().filter(func(b): return b.text == "Kick").size() == 3, "the Players page: a button for each of the others")
	wire.sent.clear()
	check("30 seconds" in _kick_asks() and not net.peers[2].has("kicked") and sent(2, "s_kicked").is_empty(), "...which asks first, and says for how long")
	main.menus.press("Kick")
	check(net.peers[2].has("kicked") and "30 seconds" in str(sent(2, "s_kicked")[0][2]), "the first kick: they go, and read for how long")
	check(net.kick_clicked(2) != "" and Moderation.bans().is_empty() and net.next_kick_bans(2), "...a double click counts once")
	goes(2)
	net.clock += 9.5
	check(not hello(12, 2) and "in 21 seconds" in str(sent(12, "s_kicked")), "back too early: how many seconds are left (%s)" % [sent(12, "s_kicked")])
	check(not hello(12, 2, "Somebody Else"), "...under another name too")
	check(hello(13, 9, "Eve"), "...somebody else comes in meanwhile")
	net.clock += 21.0
	check(hello(12, 2), "after 30 s they are let in")
	var nth: int = net.peers.keys().filter(func(id): return id != 1 and not net.peers[id].has("kicked")).find(12)
	check("not let back" in _kick_asks(nth), "...and the question says beforehand that the next one is a ban")
	check(not net.peers[12].has("kicked") and main.menus.button("Kick") == null and main.menus.button("Kick and ban") != null, "...which takes two clicks")
	main.menus.press("Kick and ban")
	check(net.peers[12].has("kicked") and Moderation.bans().size() == 1 and Moderation.bans()[0]["name"] == "Dee", "the second kick: a ban, in the host's list")
	goes(12)
	net.clock += 1000.0
	check(not hello(14, 2), "...and it holds")
	Moderation.unban(0)
	check(hello(14, 2) and not net.next_kick_bans(14), "let back in by the host, they start over")
	# what doesn't count
	table(4)
	net.phase = "hunting"
	net.idle_limit = 60.0
	net.peers[2]["in_round"] = true
	net.peers[2]["role"] = "angel"
	net.peers[2]["active_at"] = net.clock - 100.0
	net._check_idle()
	check(net.peers[2].has("kicked"), "somebody who sat still is put out")
	net.idle_limit = 0.0
	net._throw_out(3, "cheating")
	net.phase = "lobby"
	for n in [2, 3]:
		goes(n)
		check(hello(20 + n, n) and not net.next_kick_bans(20 + n), "put out %s: back at once, and the host's next kick is still 30 s" % ("for sitting still" if n == 2 else "by the host's game"))
	net.kick_clicked(23)
	check(Moderation.bans().is_empty(), "...it is")
	# two names that look the same, and two in one house
	table(3)
	net.peers[2]["name"] = "Bob the builder"
	net.peers[3]["name"] = "Bob the builder "
	_kick_asks(1)
	main.menus.press("Kick")
	check(net.peers[3].has("kicked") and not net.peers[2].has("kicked"), "two names that differ by a space: the one clicked goes")
	net.peers[3].erase("kicked")
	check(net._named("Bob the builder ") == 3 and net._named("bob the BUILDER") == 2, "...by name too")
	table(3)
	net.peers[2]["name"] = net._clean_name("Bob the builder, the second")
	net.peers[3]["name"] = net._clean_name("Bob the builder x")
	check(net._clean_name("Abe the builder x") == "Abe the builder" and net.peers[3]["name"] == "Bob the builder" and net._clean_name("Bob the builder y") == "Bob the builder2",
			"a name cut at a space ends at the word, and the next one like it gets a number")
	table(3)
	for id in [2, 3]:
		net.peers[id]["keys"].append("ip:house")
	net.kick_clicked(2)
	check(not net.next_kick_bans(3), "two in one house: a kick of one is not the other's first")
	# the Players page
	table(3)
	main.online_lobby(net.peers.values().map(func(r): return r["name"]), "lobby")
	main.menus.go("players")
	var row: Node = main.players_panel._rows.find_children("*", "Label", true, false).filter(func(l): return l.text == "P3")[0].get_parent().get_parent()
	row.find_children("*", "Button", true, false).filter(func(b): return b.text == "Kick")[0].pressed.emit()
	check("P3" in main.menus.words() and "30 seconds" in main.menus.words() and not net.peers[3].has("kicked"), "Kick asks first, by name")
	net.peers[9] = net._new_record("New")
	goes(2)
	main.online_lobby(net.peers.values().map(func(r): return r["name"]), "lobby")
	main.menus.refresh()
	check(main.menus.press("Kick") and net.peers[3].has("kicked") and not net.peers[4].has("kicked"), "somebody comes and goes meanwhile: the one that was clicked is the one that goes")
	main.menus.jump(0)
	table(3)
	main.online_scoreboard([["P1", "", 0, [], false, false, true], ["P2", "", 9, [], false, true, false], ["P3", "", 9, [], false, false, false]])
	check(main._chat_command("/kick P3") and net.peers[3].has("kicked"), "/kick")
	main.menus.close()


# ---------------------------------------------------------------- the vote

# `by` asks for a vote about this player; what they are told.
func asks(by: int, about: String) -> String:
	net.clock += 2.0
	wire.sender = by
	net.vote_kick_ask(about)
	var got := sent(by, "vote_kick_told")
	return got[-1][2][0] if not got.is_empty() else ""


func votes(id: int, yes: bool, n := -1) -> void:
	wire.sender = id
	net.vote_kick_say(net.kick_vote._n if n < 0 else n, yes)
	net.kick_vote.tick()


func on() -> bool:
	return not net.kick_vote._open.is_empty()


# Everybody has been here for long, a round runs, and the host has gone for a coffee.
func quiet_table(guests: int) -> void:
	table(guests)
	later(500.0)
	net.kick_vote.round_began = net.clock
	net.phase = "hunting"
	for id in net.peers:
		net.peers[id]["role"] = "angel" if id % 2 == 0 else "demon"
	net.kick_vote.touched()
	later(1.0)


func _vote_rules() -> void:
	var kv = net.kick_vote
	quiet_table(5)
	check("while the host is away" in asks(2, "P3") and not on(), "the host is there: no vote")
	later(KickVote.AWAY_AFTER)
	check(kv.can and range(2, 7).all(func(id): return sent(id, "vote_kick_show")[-1][2] == [true, []]), "the host has touched nothing for 3 minutes: everybody's game hears that votes may be")
	check("Nobody can vote to kick the host" in asks(2, "P1") and not on() and not net.peers[1].has("kicked"), "a vote against the host is refused by the host's game")
	check(asks(2, "P2") != "" and not on(), "...nor against oneself")
	check("aren't here" in asks(2, "Nobody") and not on(), "...nor somebody who isn't there")
	net.peers[7] = net._new_record("P7")
	net.peers[7]["keys"] = [Moderation.key("install", who(7))]
	later(200.0)
	check("from the next round on" in asks(7, "P3") and not on(), "whoever came in during this round can't ask for one")
	wire.sent.clear()
	check("The vote is on: 3 of 4" in asks(2, "P3") and on(), "P2 asks for a vote about P3: 3 of the 4 others have to say yes")
	var rows := range(2, 8).map(func(id): return sent(id, "vote_kick_show")[-1][2][1])
	check(rows.all(func(r): return r[1] == "P3" and r[2] == 1 and r[3] == 3) and rows.map(func(r): return r[5]) == [2, 3, 1, 1, 1, 0], "...everybody sees it, and who still can say something, may")
	check(rows.all(func(r): return r.size() == 6 and (typeof(r[1]) == TYPE_STRING) and not "angel" in str(r) and not "demon" in str(r)) and wire.sent.all(func(m): return m[1] in ["vote_kick_show", "vote_kick_told"]),
			"...a name and numbers, the same for both teams")
	check("already" in asks(4, "P5"), "one vote at a time")
	votes(7, true)
	votes(2, true)
	votes(3, false)
	votes(4, true, kv._n - 1)
	check(kv._open["yes"] == [2] and kv._open["no"].is_empty(), "the newcomer, somebody twice, the one it is about, and a vote for another one: none counts")
	votes(4, true)
	check(on() and not net.peers[3].has("kicked"), "two of four: not yet")
	votes(5, true)
	check(net.peers[3].has("kicked") and not on() and "30 seconds" in str(sent(3, "s_kicked")[0][2]), "three: out for 30 seconds")
	check(Moderation.bans().is_empty() and not net.next_kick_bans(3), "...it is no ban, and doesn't count as the host's kick")
	goes(3)
	check(not hello(13, 3, "P3") and "seconds" in str(sent(13, "s_kicked")), "...too early")
	later(31.0)
	check(hello(13, 3, "P3"), "...and back")
	check("another vote in 5 minutes" in asks(2, "P3"), "whoever asked waits 5 minutes")
	check("The vote is on" in asks(4, "P3"), "...somebody else needn't")
	later(1.0)
	votes(5, true)
	votes(6, true)
	check(net.peers[13].has("kicked") and Moderation.bans().is_empty(), "voted out a second time")
	goes(13)
	later(500.0)
	check(not hello(14, 3), "...out of this room for good, and not in the host's list")
	kv.touched()
	later(0.1)
	check("voted out: P3." in main._chat_lines[-1][0].text and kv._gone.is_empty(), "the host is back, and reads who was voted out")


func _vote_ends() -> void:
	var kv = net.kick_vote
	var start := func(guests: int) -> void:
		quiet_table(guests)
		later(KickVote.AWAY_AFTER)
		asks(2, "P3")
	start.call(5)
	check(on(), "(a vote is on)")
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	root.push_input(drift)
	later(0.1)
	check(on(), "a pad's stick that drifts is not the host")
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(3, 0)
	root.push_input(mouse)
	wire.sent.clear()
	later(0.1)
	check(not on() and not kv.can and sent(2, "vote_kick_show")[-1][2] == [false, []] and "The host is back" in str(sent(4, "s_announce")), "the host moves the mouse: the vote is off, and everybody is told")
	votes(4, true)
	votes(5, true)
	check(not net.peers[3].has("kicked"), "...votes that come in after that do nothing")
	later(KickVote.AWAY_AFTER)
	check("The vote is on" in asks(2, "P3"), "...and once the host is away again, the same one may ask again")
	later(29.0 - 2.0)
	check(on(), "28 s: still on")
	later(4.0)
	check(not on() and not net.peers[3].has("kicked"), "after 30 s without enough of them: they stay")
	check("a moment ago" in asks(4, "P3") and "The vote is on" in asks(4, "P5"), "...and are left alone for 5 minutes, but not the others")
	start.call(5)
	votes(4, false)
	check(on(), "one no: still on")
	votes(5, false)
	check(not on() and not net.peers[3].has("kicked"), "two of four say no: it can't be reached any more, and is over")
	start.call(5)
	goes(3)
	later(0.1)
	check(not on(), "the one it is about leaves: over")
	for guests in [2, 3]:
		start.call(guests)
		check(on() == (guests == 3), "%d in the room: %s" % [guests + 1, "a vote" if guests == 3 else "none"])
	check(net.kick_vote.needed(2) == 2 and net.kick_vote.needed(3) == 2 and net.kick_vote.needed(4) == 3 and net.kick_vote.needed(5) == 3, "...more than half, and two at least")
	start.call(5)
	kv._open = {}
	net.phase = "building"
	later(0.1)
	check(not kv.can, "while building together there are none")
	net.phase = "lobby"


# A guest's screen: the bar, the two keys, and the Players window.
func _bar() -> void:
	table(4)
	net.is_host = false
	wire.line = OfflineMultiplayerPeer.new()
	main._hide_menus()
	var bar: Control = main.hud_layer.find_child("KickVoteBar", true, false)
	net.kick_vote.told(true, [7, "P3", 1, 3, 24.0, 1])
	for i in 3:
		await process_frame
	check(bar.visible and "kick P3" in bar._line.text and "[F5] Yes" in bar._line.text and "1 of 3" in bar._line.text and "24 s" in bar._line.text, "the bar: %s" % bar._line.text)
	check(bar.mouse_filter == Control.MOUSE_FILTER_IGNORE and not main._any_panel_open(), "...it takes no mouse")
	wire.sent.clear()
	for i in 2:
		for down in [true, false]:
			var k := InputEventKey.new()
			k.physical_keycode = KEY_F6
			k.pressed = down
			root.push_input(k)
	await process_frame
	check(sent(1, "vote_kick_say").map(func(m): return m[2]) == [[7, false]] and "You have voted" in bar._line.text, "one key, one vote")
	net.kick_vote.told(true, [8, "P4", 1, 3, 24.0, 3])
	await process_frame
	check("whether to kick you" in bar._line.text and not "Yes" in bar._line.text, "the one it is about: %s" % bar._line.text)
	for junk in [[], [1], [1, 2, 3, 4, 5, 6], ["a", "b", 1, 1, 1.0, 1], [1, "x", 1, 1, NAN, 1]]:
		net.kick_vote.told(true, junk)
		await process_frame
		check(not bar.visible, "nothing to show for %s" % [junk])
	main.online_scoreboard([["P1", "", 0, [], false, false, true], ["P2", "", 9, [], false, true, false], ["P3", "", 9, [], false, false, false]])
	check(_buttons().filter(func(b): return b.text == "Vote out").size() == 1 and "host seems to be away" in main.menus.words(), "the Players page: a vote about anybody but the host and oneself")
	wire.sent.clear()
	_press("Vote out")
	check(sent(1, "vote_kick_ask").is_empty() and main.menus.press("Start the vote"), "...which asks first")
	check(sent(1, "vote_kick_ask").map(func(m): return m[2]) == [["P3"]], "...a click asks the host's game")
	net.kick_vote.told(false, [])
	check(not _buttons().any(func(b): return b.text == "Vote out") and not "host seems to be away" in main.menus.words(), "...and with the host there, no such button")
	main.menus.close()
	net.is_host = true


# ---------------------------------------------------------------- who may save a copy of the host's map: the host's side

func file_of(called: String) -> String:
	return MapData.user_path_for(called, false)


# Our maps folder: what is in each file.
func folder() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(MapData.USER_DIR):
		out[f] = FileAccess.get_md5(MapData.USER_DIR.path_join(f))
	return out


# What they were last told.
func told(id: int) -> bool:
	return sent(id, "your_copy")[-1][2][1]


func _who_may_save() -> void:
	for f in folder():
		DirAccess.remove_absolute(MapData.USER_DIR.path_join(f))
	table(3)
	net.set_guests_build(true)
	net.start_building()
	var ed = main.editor
	check(net.may_build(2) and [2, 3, 4].all(func(id): return not net.may_save(id) and not told(id)), "everybody may build: that lets nobody save a copy of the map")
	net.build_set_can(2, true)
	check(not net.may_save(2) and not told(2), "...nor does the click that lets one build")
	wire.sent.clear()
	net.build_set_save(2, true)
	check(net.may_save(2) and told(2) and not net.may_save(3) and sent(3, "your_copy").is_empty(), "one click: that one may, and nobody else")
	net.build_set_can(3, false)
	net.build_set_save(3, true)
	check(net.may_save(3) and not net.may_build(3), "one who only looks may be let as well")
	net.build_set_save(3, false)
	# this map
	ed.set_setting("name", "Keep one")
	check(ed.save() and net.may_save(2), "the host saves the map under a name: the yes stays")
	ed.set_setting("name", "Keep two")
	check(net.may_save(2) and ed.save() and ed.path == file_of("Keep two") and net.may_save(2), "...and renames it and saves it again: it stays")
	ed.set_setting("size", 70)
	check(ed.autosave() and net.may_save(2), "...so it does with an autosave")
	wire.sent.clear()
	ed.open(file_of("Keep one"))
	check(sent(2, "s_build_map").size() == 1 and not net.may_save(2) and not told(2), "another map is opened: no, and they are told with it")
	net.build_set_save(3, true)
	ed.open(file_of("Keep two"))
	check(net.may_save(2) and told(2) and not net.may_save(3), "the first one again: each has what they were let for that map")
	ed.new_map()
	check(not net.may_save(2) and not told(2), "a new map: no")
	net.build_set_save(2, true)
	ed.new_map()
	check(not net.may_save(2), "...and the next new one: no")
	# the lobby in between
	ed.open(file_of("Keep two"))
	net.build_end()
	net.start_building()
	check(net.may_save(2) and told(2), "back to the lobby, and the same map again: still yes")
	net.build_end()
	main.load_map(MapData.load_file(file_of("Keep one")), file_of("Keep one"))
	net.start_building()
	check(not net.may_save(2) and net.may_save(3), "another map is picked in the lobby: that one's")
	net.build_end()
	main.load_map(MapData.load_file(file_of("Keep two")), file_of("Keep two"))
	net.start_building()
	check(net.may_save(2) and not net.may_save(3), "...and the first one")
	ed.open(MapData.BUILT_IN[0])
	net.build_set_save(4, true)
	net.build_end()
	net.start_building()
	check(net.may_save(4), "a map without a file of its own, and back from the lobby: still yes")
	net.build_end()
	main.load_map(MapData.load_file(file_of("Keep two")), file_of("Keep two"))
	net.start_building()
	check(net.may_save(2) and not net.may_save(4), "...and it is for that one only")
	# them
	goes(2)
	check(hello(12, 2, "Other Name") and net.may_save(12) and told(12), "leaves and comes back, under another name too: still yes")
	check(hello(13, 9) and not net.may_save(13) and not told(13), "somebody new: no")
	net.build_set_save(12, false)
	check(not net.may_save(12) and not told(12), "taken back")
	goes(12)
	check(hello(14, 2) and not net.may_save(14) and not told(14), "...and it stays so when they come back")
	for id in [3, 4]:
		net.peers[id]["keys"] = ["ip:house"]
	net.build_set_save(3, true)
	check(net.may_save(3) and not net.may_save(4), "two in one house: only the one clicked")
	goes(3)
	net.peers[23] = net._new_record("P3")
	net.peers[23]["keys"] = ["ip:house"]
	check(not net.may_save(23), "...and nobody is known again by an address")
	net.build_end()
	table(2)
	net.start_building()
	check(not net.may_save(2), "another room: no")


# The Builders list, on the host's screen.
func _the_hosts_list() -> void:
	var ed = main.editor
	for id in [2, 3]:
		net.peers[id]["name"] = "WWWWWWWWWWWWWWW%d" % id   # (as long as a name can be)
	var show := func() -> void:
		net._build_cam_accum = 1.0
		net._build_tick(0.0)
		for i in 3:
			await process_frame
	var find := func(text: String) -> Array:
		return ed._builders_box.find_children("*", "Button", true, false).filter(func(b): return b.text == text)
	await show.call()
	check(find.call("✖ View only").size() == 2 and find.call("✖ Can't save").size() == 2, "the Builders list: two switches a name, both off")
	var edge: Rect2 = ed._right_panel.get_global_rect()
	var parts: Array = ed._builders_box.find_children("*", "Button", true, false) + ed._builders_box.find_children("*", "Label", true, false)
	check(parts.size() >= 7 and parts.all(func(c): return c.get_global_rect().position.x >= edge.position.x and c.get_global_rect().end.x <= edge.end.x and c.size.x >= c.get_minimum_size().x),
			"...the longest names and both switches fit across the panel (%s in %s)" % [parts.map(func(c): return roundi(c.size.x)), roundi(edge.size.x)])
	find.call("✖ Can't save")[1].button_pressed = true
	check(net.may_save(3) and not net.may_save(2) and not net.may_build(3), "a click on the second: that one may save, and still only looks")
	await show.call()
	check(find.call("✔ Can save").size() == 1, "...and it shows")
	ed.new_map()
	await show.call()
	check(find.call("✖ Can't save").size() == 2, "another map: both are off again")
	check(ed._save_button.visible and ed._save_button.text == "Save" and ed._shared_check.visible and not ed._copy_line.visible, "the host's own Save is as ever")
	net.build_end()


# ---------------------------------------------------------------- ...and every way a guest's game has of keeping it

# We build along on somebody's map.
func guest_on(m: Dictionary, no: int, may: bool) -> void:
	net.is_host = false
	main.online_build_start(m, true)
	net.your_copy(no, may)


# We are in somebody's room, and their map has come.
func in_their_room(m: Dictionary) -> void:
	main._make_net()
	main.mode = "online"
	main.net.s_map(net.pack_map(MapData.to_text(m)))


func at_the_menu() -> void:
	await process_frame   # (the net we had is gone by then)
	main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()   # (as a game has it that was never online)


func _press_save() -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_S
	k.physical_keycode = KEY_S
	k.ctrl_pressed = true
	k.pressed = true
	main.editor._key(k)


func leave_buttons() -> Array:
	main.editor.ask_leave()
	var out: Array = main.editor._leave_buttons.get_children().map(func(b): return b.text)
	main.editor._leave_holder.visible = false
	return out


func _every_way() -> void:
	var ed = main.editor
	var ours := MapData.clean(MapData.empty_map("Ours"))
	ours["pieces"].append({"id": "mine", "type": "block", "pos": [1, 0.5, 1], "size": [2, 1, 1]})
	var theirs := MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "name": "Theirs", "pieces": [{"id": "box", "type": "block", "pos": [8, 0.5, 4], "size": [1, 1, 1]}]})
	var other := theirs.duplicate(true)
	other["name"] = "Theirs too"
	main._editor_map = {}
	var before := folder()
	# something of our own, to paste there
	ed.enter(ours)
	ed.select(ed.index_of("mine"))
	ed.clip_copy()
	guest_on(theirs, 5, false)
	check(ed.can_edit and not ed.may_keep(), "a guest who may build, and wasn't let save the map")
	ed.clip_paste()
	check(ed.placing == ed.COPY, "...can paste a piece of their own into it")
	var n: int = ed.map["pieces"].size()
	ed._put_copy(Vector3(3, 0.5, 3))
	check(ed.map["pieces"].size() == n + 1, "...and put it down")
	check(not ed._save_button.visible and not ed._shared_check.visible and ed._copy_line.visible and ed._copy_line.text == ed.ONLY_HOST, "no Save button, and a line that says why (%s)" % ed._copy_line.text)
	check(not ed.shortcuts().any(func(s): return s[0] == "Ctrl-S"), "...nor is the key among the shortcuts")
	ed.dirty = true
	ed._say("", 0.0)
	check(not ed.save() and ed.status.text == ed.ONLY_HOST, "saving: no")
	ed._say("", 0.0)
	_press_save()
	check(ed.status.text == ed.ONLY_HOST, "Ctrl + S: no")
	check(not ed.autosave(), "autosave: no")
	ed.save_on_closing()
	check(not leave_buttons().any(func(t): return "Save" in t) and ed.ONLY_HOST in ed._leave_text.text, "leaving: no such button, and the same line")
	ed._confirm = ""
	ed._try_exit()
	check(ed.ONLY_HOST in ed.status.text, "...the bar's Leave says it too")
	main._keep_editor_map()
	check(main._editor_map.is_empty(), "Creative remembers nothing of it")
	check("stays with the host" in main._rescue_building() and main._editor_map.is_empty(), "the connection is lost: nothing of it is kept, and the menu says so")
	check(folder() == before, "...and no file was written by any of that")
	# Ctrl + C
	ed.select(ed.index_of("box"))
	ed.clip_copy()
	check(not "another map" in ed.status.text, "Ctrl + C in the host's map: %s" % ed.status.text)
	ed.clip_paste()
	check(ed.placing == ed.COPY, "...can be pasted in it")
	net.s_build_map(net.pack_map(MapData.to_text(other)))
	net.your_copy(6, true)
	check(ed.placing == "" and ed.map["name"] == "Theirs too" and ed.may_keep(), "the host opens another map, and lets us save that one: what we carried is gone")
	ed.clip_paste()
	check(ed.placing == "" and "stays there" in ed.status.text, "...and what was copied stays in the first one (%s)" % ed.status.text)
	net.s_build_map(net.pack_map(MapData.to_text(theirs)))
	net.your_copy(5, false)
	ed.clip_paste()
	check(ed.placing == ed.COPY, "...where it can be pasted again")
	ed.leave()
	check(not ed.may_keep() and not ed.save() and not ed.autosave(), "after leaving, the map is still not ours")
	ed.save_on_closing()
	ed.enter(ours)
	ed.clip_paste()
	check(ed.placing == "" and "stays there" in ed.status.text and ed.may_keep(), "in a map of our own: nothing of theirs to paste")
	check(folder() == before, "...and still no file")
	# let
	guest_on(theirs, 5, false)
	ed.select(ed.index_of("box"))
	ed.clip_copy()
	net.your_copy(5, true)
	check(ed.status.text == ed.HOST_LETS and ed._copy_line.text == ed.HOST_LETS and ed._save_button.visible and ed._save_button.text == "Save a copy" and ed._shared_check.visible, "the host lets us: the button is there, and the line says so")
	check(leave_buttons().has("Save a copy, then leave") and ed.shortcuts().any(func(s): return s[0] == "Ctrl-S"), "...with the other ways")
	ed.set_can_edit(false)
	check(ed._save_button.visible and ed.save() and MapData.load_file(file_of("Theirs")).get("pieces", []).size() == ed.map["pieces"].size(), "a copy is saved, by one who only looks as well")
	ed.set_can_edit(true)
	check("rescued" in main._rescue_building() and main._editor_map["name"] == "Theirs" and main._editor_map["_path"] == "", "the connection is lost: a copy is kept, as a map of our own")
	main._editor_map = {}
	ed.leave()
	ed.enter(ours)
	ed.clip_paste()
	check(ed.placing == ed.COPY, "...and what was copied comes along")
	# taken back, and the next map
	guest_on(theirs, 5, true)
	ed.ask_leave()
	net.your_copy(5, false)
	check("took that back" in ed.status.text and not ed.save() and not ed._leave_buttons.get_children().any(func(b): return "Save" in b.text), "taken back: no again, in the open window too")
	ed._leave_holder.visible = false
	before = folder()
	net.your_copy(5, true)
	ed.save()
	other["name"] = "Theirs"
	other["size"] = 90
	net.s_build_map(net.pack_map(MapData.to_text(other)))
	check(not ed.may_keep() and not ed.save(), "another map comes: no, before the host has said anything about it")
	net.your_copy(6, false)
	check(not ed.save() and MapData.load_file(file_of("Theirs"))["size"] == 60, "...and after")
	net.your_copy(6, true)
	check(not ed.save() and "Replace" in ed._save_button.text and MapData.load_file(file_of("Theirs"))["size"] == 60, "let save that one too, and it has the same name: we are asked before it replaces the other")
	# done building, and we go
	net.your_copy(6, false)
	main.online_build_end()
	in_their_room(theirs)
	main._show_menu("")
	await at_the_menu()
	check(main.map_data["name"] != "Theirs", "building has ended and we leave: the host's map doesn't stay behind our menu (%s)" % main.map_data["name"])
	# the host's own ways
	net.is_host = true
	main.net = net
	main.mode = "online"
	net.phase = "building"
	main._editor_map = {}
	main.map_data = MapData.clean(ours)
	main.map_path = ""
	main.begin_building_host()
	ed.dirty = true
	check(ed.may_keep() and ed.autosave() and FileAccess.file_exists(file_of("Ours")), "the host's autosave")
	ed.set_setting("size", 45)
	check(ed.save() and MapData.load_file(file_of("Ours"))["size"] == 45, "...the host's save")
	ed.set_setting("size", 50)
	check("rescued" in main._rescue_building() and main._editor_map["_path"] == file_of("Ours") and main._editor_map["_dirty"], "...and what is kept when the host's connection is lost: as ever")
	ed.save_on_closing()
	var made := folder().keys().filter(func(f): return f.ends_with(".json") and not before.has(f))
	check(made.size() == 3, "...with a file each (%s)" % ", ".join(made))
	ed.leave()
	main._editor_map = {}
	for f in folder():
		DirAccess.remove_absolute(MapData.USER_DIR.path_join(f))


# ---------------------------------------------------------------- a map we only played on is the host's as well

func _only_played() -> void:
	main.mode = "menu"
	main.building_online = false
	var had = main._settings.get_value("maps", "last", null)
	var own := file_of("Our last one")
	MapData.save_file(MapData.clean(MapData.empty_map("Our last one")), own)
	main._settings.set_value("maps", "last", own)
	main.load_map(MapData.load_file(own), own)
	main._editor_map = {}
	var before := folder()
	var theirs := MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "name": "Only played", "pieces": [{"id": "box", "type": "block", "pos": [8, 0.5, 4], "size": [1, 1, 1]}]})
	for how in ["leave the lobby", "leave a round", "are kicked", "lose the connection"]:
		in_their_room(theirs)
		var there: bool = main.map_data["name"] == "Only played" and main.map_path == ""
		match how:
			"leave the lobby": main._show_menu("")
			"leave a round":
				main.state = main.State.HUNTING
				main._show_menu("")
			"are kicked": main.net.s_kicked("The host kicked you.")
			"lose the connection": main.online_disconnected("The host left the game.")
		await at_the_menu()
		check(there and main.mode == "menu" and main.net == null and main.map_path == own and main.map_data["name"] == "Our last one", "we played on the host's map and %s: our own last map is behind the menu again (%s)" % [how, main.map_data["name"]])
	check(main._editor_map.is_empty() and folder() == before and not MapData.list_maps().any(func(e): return e["name"] == "Only played") and main._settings.get_value("maps", "last", "") == own,
			"Creative remembers nothing of theirs, no file of it is among our maps, and the last map is still ours")
	main.start_practice()
	check(main.mode == "practice" and main.map_data["name"] == "Our last one", "Practice is on ours")
	main._show_menu("")
	main.mode = "online"
	main.begin_building_host()
	check(main.editor.map["name"] == "Our last one" and main.editor.path == own, "...and so is a Build together of our own")
	main._show_menu("")
	check(main.map_path == own and main.map_data["name"] == "Our last one" and not main.building_online, "...which is behind the menu after that, too")
	# nothing to bring back
	var world: Node = main.world_root
	main._make_net()
	main.mode = "online"
	main._show_menu("Couldn't connect.")
	await at_the_menu()
	check(main.world_root == world and main.map_path == own, "gone before the host's map has come: ours was never away, and isn't made again")
	main._make_net()
	main.net.is_host = true
	main.mode = "online"
	main.load_map(theirs)
	main._show_menu("")
	await at_the_menu()
	check(main.map_data["name"] == "Only played", "a host's own way back: the menu has the map they were on, as ever")
	DirAccess.remove_absolute(own)
	main._settings.set_value("maps", "last", had)   # (null takes it out)
