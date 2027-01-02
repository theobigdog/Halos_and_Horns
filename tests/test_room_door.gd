# What a host sets for the room, and the host's game stands by (Dec 28): the password at the door, how many start as angels, skills that
# are off, and what everybody who joins is told of it.
#   godot --headless -s res://tests/test_room_door.gd [-- --port=7868]        under a minute
#
# The host is the real game. The guests are the real net_game.gd, each under a stand-in for main.gd: over the real relay_peer.gd with the
# relay itself left out (Line: everything that goes over it can be read here), the same with Steam's accounts, and by address.
# (Rules, times and rotations saved by name: test_host_sets.gd.)
extends SceneTree

const GameRules = preload("res://scripts/game_rules.gd")
const HostSets = preload("res://scripts/host_sets.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const Moderation = preload("res://scripts/moderation.gd")
const NetGame = preload("res://scripts/net_game.gd")
const RelayPeer = preload("res://scripts/relay_peer.gd")
const RelayLine = preload("res://scripts/relay_line.gd")

const WORD := "Open Sesame 7"

# The line to the relay, without a relay.
class Line extends RelayLine:
	var me := 1
	var others := {}          # number -> Line
	var evs: Array = []       # what has come in
	var said := PackedByteArray()   # everything we ever sent
	func start(_thread := true) -> void: pass
	func stop() -> void: pass
	func keep_alive() -> void: pass
	func flush() -> void: pass
	func close(_words := false) -> void: pass
	func quiet_ms() -> int: return 0
	func ping_to(_id: int, otherwise: int) -> int: return otherwise
	func read() -> Array:
		var out := evs
		evs = []
		return out
	func send(to: int, p: PackedByteArray, channel: int, _flags: int) -> void:
		said.append_array(p)
		if others.has(to):
			others[to].evs.append(["data", me, p.duplicate(), channel])

# The same as a room over Steam looks to net_game.gd: it knows everybody's account, and what Steam calls them.
class SteamLike extends RelayPeer:
	var accounts := {}
	func account_of(id: int) -> int: return accounts.get(id, 0)
	func name_of(id: int) -> String: return "S%d" % id

class NoEditor extends RefCounted:
	var online := false

# As much of main.gd as a guest's net_game.gd needs.
class Guest extends Node3D:
	enum State { LOBBY, HIDING, HUNTING, ENDED }
	var state := State.LOBBY
	var game_build := 0
	var game_version := "dev"
	var loadout := {"angel": ["dash", "cherub"], "demon": ["fire", "fly"]}
	func skills_now() -> Dictionary: return loadout
	var told_skills := []     # every skills_told
	func skills_told(two: Dictionary) -> void: told_skills.append(two)
	var map_data := {}
	var outfits := {"angel": {}, "demon": {}}
	var net
	var editor := NoEditor.new()
	var line: Line
	var ended := []           # every online_disconnected
	var asked := []           # every ask_password
	var houses := []          # every house_told
	func worn_outfits() -> Dictionary: return outfits
	func in_online_round() -> bool: return false
	func map_pending() -> bool: return false
	func take_map(m, _text, then) -> void:
		map_data = m
		then.call()
	func online_next_round(_k, _s, _n, _l) -> void: pass
	func online_vote_open(_c, _n) -> void: pass
	func online_vote_count(_n) -> void: pass
	func online_vote_done(_c, _e, _n) -> void: pass
	func online_round_start(_s, _r, _p, _ph, _t) -> void: pass
	func online_lobby(_n, _p) -> void: pass
	func online_scoreboard(_r) -> void: pass
	func online_back(_b) -> void: pass
	func online_phase(_p, _s) -> void: pass
	func online_count(_n) -> void: pass
	func online_round_end(_m) -> void: pass
	func online_back_to_lobby() -> void: pass
	func online_disconnected(m) -> void:
		ended.append(m)
		net.leave()
	func house_told(d) -> void: houses.append(d)
	func ask_password(wrong) -> void: asked.append(wrong)
	func set_bonuses_changed(_l) -> void: pass
	func announce(_t) -> void: pass
	func chat_line(_a, _b = null, _c = null) -> void: pass
	func show_chat(_who, _role, _text, _team) -> void: pass
	func fx(_k, _a) -> void: pass
	func apply_prop_state(_a, _b) -> void: pass

# Everything that is printed, and every error.
class Log extends Logger:
	var said := ""
	var errors := []
	func _log_message(message: String, _error: bool) -> void:
		said += message
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		said += code + rationale
		if type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])

var failures := 0
var port := 7868
var main
var net
var line: Line
var heard := []               # every Line there was
var guests: Array = []
var logged := Log.new()
var next_id := 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	OS.add_logger(logged)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func picture() -> void:
	net.multiplayer.poll()
	for g: Guest in guests:
		if g.net.multiplayer.multiplayer_peer != null:
			g.net.multiplayer.poll()
	await process_frame


func until(so: Callable, seconds := 15.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > end:
			return false
		await picture()
	return true


func pictures(n: int) -> void:
	for i in n:
		await picture()


# A guest, and no more: they come to the door by themselves. `player`: which copy of the game it is (the file with its number).
func guest(player: String) -> Guest:
	next_id += 1
	var top := Node.new()
	top.name = "G%d" % next_id
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	var g := Guest.new()
	g.name = main.name
	g.game_build = main.game_build
	g.visible = false
	top.add_child(g)
	g.net = NetGame.new()
	g.net.name = net.name
	g.net.main = g
	g.add_child(g.net)
	g.net.set_process(false)
	g.net.set_physics_process(false)
	Moderation.ID_PATH = "user://door_%s.txt" % player
	guests.append(g)
	return g


# ...in our room with a code. (`account`: over Steam, that one)
func knock(who: String, build := 0, account := 0) -> Guest:
	var g := guest(who)
	g.game_build += build
	g.net.join_relay("127.0.0.1", 9, "ABCDE", who)
	var p: RelayPeer = g.net.multiplayer.multiplayer_peer
	p._line.close()
	g.line = Line.new()
	g.line.me = next_id
	g.line.client.my_id = next_id
	g.line.others = {1: line}
	g.line.evs = [["joined"]]
	line.others[next_id] = g.line
	p._line = g.line
	heard.append(g.line)
	if account != 0:
		net.multiplayer.multiplayer_peer.accounts[next_id] = account
	line.evs.append(["peer_in", next_id])
	await until(func(): return not g.asked.is_empty() or not g.ended.is_empty() or net.peers.has(g.line.me))
	await pictures(3)
	return g


# Types it, and waits for what comes of it.
func types(g: Guest, word: String) -> bool:
	var n := g.asked.size()
	var sent: bool = g.net.say_word(word)
	if sent:
		await until(func(): return g.asked.size() > n or not g.ended.is_empty() or inside(g))
		await pictures(3)
	return sent


func inside(g: Guest) -> bool:
	return net.peers.has(g.line.me)


func cut(g: Guest) -> void:
	line.others.erase(g.line.me)
	line.evs.append(["peer_out", g.line.me])


func leaves(g: Guest) -> void:
	cut(g)
	if g.net.multiplayer.multiplayer_peer != null:
		g.net.leave()
	guests.erase(g)
	await until(func(): return not inside(g) and not g.line.me in net.multiplayer.get_peers())
	g.get_parent().queue_free()


func all_leave() -> void:
	for g in guests.duplicate():
		await leaves(g)
	net._wrong_words.clear()
	net._words_seen.clear()


func close_room() -> void:
	if main.net != null:
		main.net.leave()
		main.net.free()
		main.net = null
	await process_frame


# Our own room, open. `peer`: what it is on.
func open_room(peer: RelayPeer) -> void:
	await close_room()
	main._make_net()
	net = main.net
	peer.host("127.0.0.1", 9, NetGame.MAX_PLAYERS - 1)
	net._host_room(peer, OK, "Abe", "", "")
	main.mode = "online"
	main.player.net_mode = "server"
	net.send_loadout(main.loadout)
	main._hide_menus()
	main.online_lobby(main.lobby_names, "lobby")
	peer._line.close()
	line = Line.new()
	peer._line = line
	heard.append(line)
	line.evs = [["joined"], ["room", "ABCDE"]]
	await until(func(): return peer.room_code == "ABCDE")


func _run() -> void:
	Moderation.BANS_PATH = "user://bans_test_door.cfg"
	Moderation.REPORTS_DIR = "user://reports_test_door"
	main._settings = ConfigFile.new()
	main.host_sets.load_from(main._settings)
	main.my_name = "Abe"
	main.host_sets.change("auto_next", false)
	multiplayer_poll = false
	_the_word()
	await open_room(RelayPeer.new())
	check(net.room_on() == "relay" and net.multiplayer.multiplayer_peer.room_code == "ABCDE", "a room is open")
	main.load_map(main.MapData.load_file("res://maps/playground.json"), "res://maps/playground.json")
	await _no_word()
	await _right_and_wrong()
	await _too_often()
	await _no_answer()
	await _strange_answers()
	await _others_first()
	await _after_a_crash()
	await _told()
	await _skills_off()
	await _angels()
	await open_room(SteamLike.new())
	await _over_steam()
	await _by_address()
	_never_seen()
	check(logged.errors.is_empty(), "no errors on the way (%d) %s" % [logged.errors.size(), logged.errors.slice(0, 3)])
	OS.remove_logger(logged)
	main.net.leave()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


func _the_word() -> void:
	var n := Crypto.new().generate_random_bytes(32)
	var a := NetGame.word_proof(WORD, n, 5)
	check(a.size() == 32 and a == NetGame.word_proof(WORD, n, 5) and a != NetGame.word_proof(WORD, n, 6) and a != NetGame.word_proof(WORD.to_lower(), n, 5)
			and a != NetGame.word_proof(WORD, Crypto.new().generate_random_bytes(32), 5), "an answer is good for one word, one question and one place on the line")
	check(NetGame.clean_word("  a word\n") == "a word" and NetGame.clean_word(" \t ") == "" and NetGame.clean_word("x".repeat(500)).length() == NetGame.WORD_LONG, "spaces around it don't count, and it has an end")


func _no_word() -> void:
	main.room_password = "   "
	var ann := await knock("Ann")
	check(inside(ann) and ann.asked.is_empty(), "no password: nobody is asked for one")
	check(not ann.net.say_word("hello"), "...and there is nothing to answer")
	await all_leave()


func _right_and_wrong() -> void:
	main.room_password = " %s " % WORD
	var ann := await knock("Ann")
	check(ann.asked == [false] and not inside(ann), "a password: whoever joins is asked")
	await pictures(30)
	check(not inside(ann) and ann.houses.is_empty() and ann.map_data.is_empty() and ann.asked == [false], "...and until they answer they hear nothing of the room")
	check(not await types(ann, "  ") and ann.asked == [false], "nothing typed: nothing is sent")
	await types(ann, WORD.to_lower())
	check(ann.asked == [false, true] and not inside(ann), "the wrong one: asked again, and told so")
	check(await types(ann, WORD) and inside(ann) and ann.ended.is_empty(), "the right one: in")
	await until(func(): return not ann.map_data.is_empty())
	check(not ann.map_data.is_empty() and ann.houses.size() == 1 and net.peers[ann.line.me]["name"] == "Ann", "...with everything everybody gets")
	check(not ann.net.say_word(WORD), "...and it is asked only once")
	ann.net.s_wants_word("x".repeat(32).to_ascii_buffer(), false)
	check(ann.asked.size() == 2, "a room one is in can't ask for it any more")
	main.room_password = "another one"
	await pictures(5)
	check(inside(ann), "changed while they are in it: nobody is put out")
	var bob := await knock("Bob")
	await types(bob, WORD)
	check(not inside(bob) and bob.asked.size() == 2, "...and the old one is wrong now")
	main.room_password = ""
	await until(func(): return inside(bob))
	check(inside(bob), "taken away: whoever stands at the door comes in")
	await all_leave()
	main.room_password = WORD


func _too_often() -> void:
	var rex := await knock("Rex")
	for i in net.WORD_TRIES:
		await types(rex, "guess %d" % i)
	check(rex.asked.size() == net.WORD_TRIES and rex.ended.size() == 1 and "Wrong password. You can try again in 60 seconds." in rex.ended[0], "%d wrong ones: out, and told for how long (%s)" % [net.WORD_TRIES, rex.ended])
	await leaves(rex)
	rex = await knock("Rex")
	check(rex.asked.is_empty() and rex.ended.size() == 1 and "Wrong password" in rex.ended[0], "...back at once: not even asked")
	await leaves(rex)
	var ann := await knock("Ann")
	await types(ann, WORD)
	check(inside(ann), "...which is nobody else's trouble")
	for k in net._wrong_words:
		net._wrong_words[k][1] -= net.WORDS_OUT + 0.1
	rex = await knock("Rex")
	check(rex.asked == [false], "...later: asked again")
	await types(rex, "guess")
	await types(rex, "guess")
	await leaves(rex)
	rex = await knock("Rex")
	check(rex.asked == [false], "two wrong ones, and joined again:")
	await types(rex, "guess")
	check(rex.ended.size() == 1 and "Wrong password" in rex.ended[0], "...the third counts with the two before")
	await all_leave()
	rex = await knock("Rex")
	await types(rex, "guess")
	await types(rex, WORD)
	check(inside(rex) and net._wrong_words.is_empty(), "the right one in the end: the wrong ones are forgotten")
	await all_leave()
	# The room as a whole looks at so many answers and no more.
	var n := 0
	while Moderation.allowed(net._words_seen, "word", net.WORDS_A_SECOND, net.WORDS_AT_ONCE, net.now()):
		n += 1
	check(n == int(net.WORDS_AT_ONCE), "%d answers at once for the whole room" % n)
	ann = await knock("Ann")
	ann.net.say_word(WORD)
	await pictures(20)
	check(not inside(ann) and ann.ended.is_empty(), "...the next one waits")
	net._words_seen.clear()
	await until(func(): return inside(ann))
	check(inside(ann), "...and is looked at then")
	await all_leave()


func _no_answer() -> void:
	var ann := await knock("Ann")
	var d: Dictionary = net._at_door[ann.line.me]
	check(not net._not_said.has(ann.line.me), "asked for the password, nobody is hurried as a line that never said anything")
	d["asked_at"] = net.now() - net.WORD_WAIT + 1.0
	await pictures(5)
	check(ann.ended.is_empty() and net._at_door.has(ann.line.me), "%.0f s of typing: still there" % (net.WORD_WAIT - 1.0))
	await types(ann, "wrong")
	check(net._at_door[ann.line.me]["asked_at"] > net.now() - 5.0, "...a wrong one: that long again")
	net._at_door[ann.line.me]["asked_at"] = net.now() - net.WORD_WAIT - 0.1
	await until(func(): return not ann.ended.is_empty())
	check(ann.ended.size() == 1 and ann.ended[0].ends_with("Nobody typed the password in time.") and not net._at_door.has(ann.line.me), "...past %.0f s: out (%s)" % [net.WORD_WAIT, ann.ended])
	await until(func(): return not ann.line.me in net.multiplayer.get_peers())
	check(not ann.line.me in net.multiplayer.get_peers(), "...the line is let go")
	await all_leave()


# What a game might send that isn't ours.
func _strange_answers() -> void:
	var ann := await knock("Ann")
	var rex := await knock("Rex")
	var good := NetGame.word_proof(WORD, ann.net._word_asked, ann.line.me)
	rex.net.t_word.rpc_id(1, good)
	await until(func(): return rex.asked.size() == 2)
	check(not inside(rex) and rex.asked == [false, true], "somebody else's answer: wrong")
	var old: PackedByteArray = rex.net._word_asked
	for what in [[null, "a text"], [5, PackedByteArray()]]:
		for v in what:
			rex.net.t_word.rpc_id(1, v)
	await until(func(): return not rex.ended.is_empty())
	check(not inside(rex) and rex.ended.size() == 1, "answers that are none: wrong, like any other")
	ann.net.t_word.rpc_id(1, good)
	await until(func(): return inside(ann))
	check(inside(ann), "...and nobody else's game minds")
	ann.net.t_word.rpc_id(1, good)
	await pictures(5)
	check(inside(ann) and net.peers.size() == 2, "an answer from somebody who is in already: nothing")
	check(old != ann.net._word_asked and good != NetGame.word_proof(WORD, old, ann.line.me), "every question is a new one")
	# Sending on and on without having been let in counts like anything else.
	var bob := await knock("Bob")
	for i in 400:
		bob.net.t_word.rpc_id(1, PackedByteArray())
	await until(func(): return not bob.ended.is_empty())
	check(not inside(bob) and bob.ended.size() == 1, "hundreds of answers: out (%s)" % [bob.ended])
	# A host's game that asks strangely.
	var cat := await knock("Cat")
	for bad in [[null, false], ["x", false], [PackedByteArray([1, 2]), true], [Crypto.new().generate_random_bytes(32), "yes"]]:
		cat.net.s_wants_word(bad[0], bad[1])
	check(cat.asked == [false], "a strange question isn't put to anybody")
	await all_leave()


func _others_first() -> void:
	var old := await knock("Old", -1)
	check(old.asked.is_empty() and old.ended.size() == 1 and "Version mismatch" in old.ended[0], "an older game hears first that it is older")
	net.locked = true
	var ann := await knock("Ann")
	check(ann.asked.is_empty() and ann.ended.size() == 1 and NetGame.THE_LOCK in ann.ended[0], "a locked room says that it is locked")
	net.locked = false
	await all_leave()
	for t: String in ["Wrong password. You can try again in 1 second.", "Wrong password. You can try again in 60 seconds.", "Nobody typed the password in time."]:
		check(NetGame.why_sent_away(t) == t, "\"%s\" is shown as it is" % t)


func _after_a_crash() -> void:
	var ann := await knock("Ann")
	await types(ann, WORD)
	var bob := await knock("Bob")
	await types(bob, WORD)
	net.set_process(false)
	net.test_round = true   # (it never ends by itself)
	net.phase = "hunting"
	for w: Array in [[ann, "demon", 5.0], [bob, "angel", -5.0]]:
		var r: Dictionary = net.peers[w[0].line.me]
		r["role"] = w[1]
		net._new_body(r)
		r["in_round"] = true
		r["loading"] = false
		net._reset_round_mirrors(r)
		net._place(r, Vector3(w[2], 0, 0))
	var rec: Dictionary = net.peers[ann.line.me]
	rec["heard_at"] = net.now()
	cut(ann)
	await pictures(3)
	ann.net._my_place.let_go()   # (as when her game has crashed: the next one finds her place on disk)
	var again := await knock("Ann")
	check(inside(again) and net.peers[again.line.me] == rec and again.asked.is_empty(), "back after a crash: her place, and no question")
	var rex := await knock("Rex")
	check(not inside(rex) and rex.asked == [false], "somebody new in the middle of a round: asked")
	net.set_process(true)
	net.test_round = false
	net.phase = "lobby"
	for id in net.peers:
		net.peers[id]["in_round"] = false
	await all_leave()
	main.room_password = ""


# "What's different here?"
func _told() -> void:
	main.host_sets.change("gravity", 0.6)
	var ann := await knock("Ann")
	var bob := await knock("Bob")
	check(ann.houses[-1]["rules"]["gravity"] == 0.6 and ann.houses[-1]["next_map"] == net.vote.how, "on joining everybody is told what the room plays by")
	await create_timer(net.HOUSE_EVERY * 2.0).timeout
	await pictures(3)
	var n := [ann.houses.size(), bob.houses.size()]
	var now := GameRules.current
	main.host_sets.change("hunt", 240.0)
	main.host_sets.change("fire", false)
	net.set_next_map(MapVote.SURPRISE)
	await until(func(): return bob.houses.size() > n[1])
	await pictures(3)
	check(ann.houses.size() == n[0] + 1 and bob.houses.size() == n[1] + 1 and ann.houses[-1] == bob.houses[-1], "changed: they are told, once")
	var auto: String = "The next round starts when the host says so"
	check(HostSets.in_words(ann.houses[-1]) == PackedStringArray(["Exorcising time 4:00 instead of 3:00", "Gravity 60% instead of 100%", "Skills that are off: Hellfire", auto, "The next map is a surprise"]), "...in words: %s" % [HostSets.in_words(ann.houses[-1])])
	check(GameRules.current == now, "...and no rules in play are touched")
	await create_timer(net.HOUSE_EVERY * 2.0).timeout
	await pictures(3)
	check(ann.houses.size() == n[0] + 1, "nothing changed: nothing said")
	net.set_next_map(MapVote.PICK)   # (or a map drawn by lot is built after the round, and that takes its time)
	await until(func(): return ann.houses.size() > n[0] + 1)
	n = [ann.houses.size() - 1, 0]
	net.start_round()
	main.host_sets.change("gravity", 2.0)
	await create_timer(net.HOUSE_EVERY * 2.0).timeout
	await pictures(3)
	check(ann.houses.size() == n[0] + 1 and GameRules.current["gravity"] == 0.6, "changed in the middle of a round: it counts from the next one, and is told in the lobby")
	net.host_stop_round()
	await until(func(): return ann.houses.size() > n[0] + 1)
	check(ann.houses[-1]["rules"]["gravity"] == 2.0, "...there")
	# What a host's game could send that isn't ours
	now = GameRules.current.duplicate(true)
	for d in [null, 5, "x", [], {}, {"rules": {"gravity": NAN, "angels": 1e30, "skills_off": {"nothing": 1, 5: 2}, "powerups": "all"}, "hunt": INF, "hide": "x", "next_map": -9, "idle": [], "more": "x".repeat(9000)}]:
		ann.net.s_room_rules(d)
		var h: Dictionary = ann.houses[-1]
		check(h["rules"] == GameRules.clean(h["rules"]) and h["hunt"] == 180.0 and h["next_map"] in [0, 1] and not h.has("more") and HostSets.in_words(h).size() <= 2, "a strange one (%s) is read as a whole one" % str(d).left(30))
	check(GameRules.current == now, "...without touching the rules in play")
	# The real game as the guest: what the menus ask it
	var said := [0]
	main.house_changed.connect(func(): said[0] += 1)
	check(main.house_here() == main.house_now(), "the host's own game shows its own")
	net.is_host = false
	main.house_told(HostSets.told({"rules": {"skills_off": {"dash": true}}, "hunt": 300}))
	check(said[0] == 1 and main.house_here()["hunt"] == 300.0 and not main.skill_on("dash") and main.skill_on("fire") and main.house_words().size() == 2, "a guest's shows the host's: %s" % [main.house_words()])
	net.is_host = true
	check(main.skill_on("dash") and not main.skill_on("fire"), "which skills may be used is asked of the same room")
	main.host_sets.to_standard()
	main.host_sets.change("auto_next", false)
	net.set_next_map(MapVote.VOTE)
	await all_leave()


func _skills_off() -> void:
	var mine: Dictionary = main.loadout.duplicate(true)
	main.loadout = {"angel": main.Skills.clean_loadout("angel", ["dash", "leap"]), "demon": main.Skills.clean_loadout("demon", ["fire", "fly"])}
	var own: Dictionary = main.loadout.duplicate(true)
	main.player.loadout = main.loadout.duplicate(true)
	net.send_loadout(main.loadout)
	main.host_sets.change("dash", false)
	main.host_sets.change("fire", false)
	var ann := await knock("Ann")
	var rec: Dictionary = net.peers[ann.line.me]
	check(not "fire" in rec["loadout"]["demon"] and not "dash" in rec["loadout"]["angel"] and "fly" in rec["loadout"]["demon"] and "cherub" in rec["loadout"]["angel"], "skills that are off are taken out of what somebody joins with")
	ann.net.c_loadout.rpc_id(1, ["dash", "word"], ["fire", "teleport"])
	await until(func(): return "word" in rec["loadout"]["angel"])
	check(not "fire" in rec["loadout"]["demon"] and not "dash" in rec["loadout"]["angel"] and "teleport" in rec["loadout"]["demon"], "...or picks in the lobby, whatever their game sends")
	net.forced_roles = {"Abe": "angel", "Ann": "demon"}
	net.start_round()
	await pictures(5)
	check(rec["in_round"] and rec["role"] == "demon" and GameRules.current["skills_off"] == {"dash": true, "fire": true}, "a round with both off")
	check(main.loadout == own and not "dash" in main.player.loadout["angel"] and "leap" in main.player.loadout["angel"] and main._settings.get_value("loadout", "angel", own["angel"]) == own["angel"], "the host doesn't have them either, and their own picks stay as they were")
	main._try_open_shrine()   # (an angel who waits out the hiding time may pick anywhere)
	var there: Array = range(main._shrine_buttons[0].item_count).map(func(i): return main._shrine_buttons[0].get_item_metadata(i))
	check(main.shrine_panel.visible and not "dash" in there and there.size() == 1 + main.Skills.for_team("angel").size() - 1 and main._shrine_buttons[0].selected == 0, "the shrine doesn't offer what is off, and shows its place as empty")
	main._on_shrine_pick(1, "vacuum")
	main._confirm_shrine()
	await until(func(): return not main.shrine_panel.visible)
	own["angel"] = ["dash", "vacuum"]
	check(main.loadout == own and main.player.loadout["angel"] == ["", "vacuum"] and net.peers[1]["loadout"]["angel"] == ["", "vacuum"], "...a new one picked beside it: played with, and the one that is off is still theirs for later")
	net.phase = "hunting"
	rec["loadout"]["demon"][0] = "fire"   # (even if it had got in somehow)
	check(not net._skill_allowed(ann.line.me, "fire", rec["pos"]), "used all the same: the host's game says no")
	rec["loadout"]["demon"][0] = ""
	var n := logged.errors.size()
	ann.net.c_skill.rpc_id(1, "fire", rec["pos"], Vector3.FORWARD, rec["pos"], 0)
	await pictures(5)
	check(not rec["skill_ready"].has("fire") and logged.errors.size() == n, "...and nothing happens")
	check(net._skill_allowed(ann.line.me, "teleport", rec["pos"]), "(one that is on is allowed)")
	net._picks_one(rec, "demon", ["fire", "fear"])   # (the shrine)
	check(not "fire" in rec["loadout"]["demon"] and "fear" in rec["loadout"]["demon"], "...nor at the shrine")
	check(not main.skill_on("dash") and main.skill_on("fire") == false and main.skill_on("leap"), "the menus can ask which")
	main.host_sets.change("fire", true)
	main.host_sets.change("dash", true)
	check(not net._skill_allowed(1, "dash", main.player.global_position) and not "fire" in rec["loadout"]["demon"], "switched on again in the middle of a round: from the next one")
	net.host_stop_round()
	net.start_round()
	await pictures(5)
	check("fire" in rec["loadout"]["demon"] and "fear" in rec["loadout"]["demon"] and "dash" in rec["loadout"]["angel"] and main.player.loadout["angel"] == own["angel"], "...then everybody has what they picked, without having to pick it again")
	# a pick that comes when the round has begun: too late for it, and whoever sent it hears what they have
	var has: Dictionary = rec["loadout"].duplicate(true)
	ann.net.c_loadout.rpc_id(1, ["vacuum", "leap"], ["guise", "minion"])
	await until(func(): return not ann.told_skills.is_empty())
	check(ann.told_skills == [has] and rec["loadout"] == has, "a pick on its way as the round began: not for this one, and their game is told (%s)" % [ann.told_skills])
	net.host_stop_round()
	# two random skills for the host, of what is on
	main.host_sets.change("dash", false)
	main.set_random_skills("angel", true)
	var pairs := {}
	for i in 5:
		net.start_round()
		await pictures(4)
		var two: Array = main.player.loadout["angel"]
		if "dash" in two or "" in two or net.peers[1]["loadout"]["angel"] != two:
			check(false, "random skills: %s, and for the host's game %s" % [two, net.peers[1]["loadout"]["angel"]])
		pairs["+".join(two)] = true
		net.host_stop_round()
		await pictures(3)
	check(pairs.size() > 1 and main.loadout == own, "random skills: new ones for each round, never one that is off, the same for the referee, and one's own picks as they were %s" % [pairs.keys()])
	main.set_random_skills("angel", false)
	check(main.player.loadout["angel"] == own["angel"], "...switched off: one's own again")
	net.start_round()
	await pictures(4)
	check(main.player.loadout["angel"] == ["", own["angel"][1]], "...and in the round without the one that is off here")
	net.host_stop_round()
	await pictures(3)
	main.host_sets.change("dash", true)
	# all of them off: a round all the same
	for id in GameRules.SKILL_IDS:
		main.host_sets.change(id, false)
	net.start_round()
	await pictures(5)
	check(rec["loadout"]["demon"].all(func(s): return s == "") and main.player.loadout["angel"].all(func(s): return s == "") and rec["in_round"], "every skill off: a round without skills")
	net.host_stop_round()
	main.host_sets.to_standard()
	main.host_sets.change("auto_next", false)
	net.forced_roles = {}
	main.loadout = mine
	main.player.loadout = mine.duplicate(true)
	await all_leave()


func _angels() -> void:
	var wrong := []
	for players in range(1, 17):
		for wanted in range(0, 9):
			var n := NetGame.angels_for(players, wanted)
			var right: int = maxi(1, players / 2) if wanted == 0 else clampi(wanted, 1, maxi(players - 1, 1))   # (half of them: Ted's table of Jan 1 2027)
			if n != right or players > 1 and n >= players:
				wrong.append([players, wanted, n])
	check(wrong.is_empty(), "angels at the start, for 1 to 16 players and every number: as many as asked for, at least one, never everybody %s" % [wrong])
	var got := {}
	for players in [2, 3, 5, 16]:
		while net.peers.size() < players:
			await knock("P%d" % net.peers.size())
		for wanted in range(0, 9):
			main.host_sets.change("angels", wanted)
			net.start_round()
			var a: int = net.peers.values().filter(func(r): return r["in_round"] and r["role"] == "angel").size()
			var all: int = net.peers.values().filter(func(r): return r["in_round"]).size()
			got["%d/%d" % [players, wanted]] = a
			if a != NetGame.angels_for(players, wanted) or all != players:
				wrong.append([players, wanted, a, all])
			net.host_stop_round()
			await pictures(2)
	check(wrong.is_empty() and got.size() == 36, "...and so do real rounds of 2, 3, 5 and 16 (%s) %s" % [got["16/0"], wrong])
	await all_leave()
	main.host_sets.change("angels", 5)
	for side in ["angel", "demon"]:
		net.solo_role = side
		net.start_round()
		check(net.peers[1]["role"] == side and net.solo_round, "on your own you are what you picked: %s" % side)
		net.host_stop_round()
	main.host_sets.to_standard()
	main.host_sets.change("auto_next", false)


# Over Steam a person is their account, whatever their game says it is.
func _over_steam() -> void:
	main.room_password = WORD
	var rex := await knock("Rex", 0, 71)
	check(rex.asked == [false] and not inside(rex), "over Steam: asked the same")
	await types(rex, "guess")
	await types(rex, "guess")
	await leaves(rex)
	rex = await knock("Somebody else", 0, 71)
	await types(rex, "guess")
	check(rex.ended.size() == 1 and "Wrong password" in rex.ended[0], "...the same account in another copy of the game: its wrong ones go on counting")
	var ann := await knock("Rex", 0, 72)
	await types(ann, WORD)
	check(inside(ann) and str(net.peers[ann.line.me]["name"]).begins_with("S"), "...another account in the same copy: none of its business, and in with the right one, by their Steam name")
	await all_leave()


func _by_address() -> void:
	await close_room()
	main._make_net()
	net = main.net
	check(net.host(port, "Abe") == OK, "a game by address (port %d)" % port)
	main.mode = "online"
	main.player.net_mode = "server"
	main.online_lobby(main.lobby_names, "lobby")
	var ann := guest("Ann")
	ann.net.join("127.0.0.1", port, "Ann")
	await until(func(): return not ann.asked.is_empty())
	check(ann.asked == [false] and net.peers.size() == 1, "...asks too")
	ann.net.say_word("no")
	await until(func(): return ann.asked.size() == 2)
	ann.net.say_word(WORD)
	await until(func(): return net.peers.size() == 2)
	check(ann.asked == [false, true] and net.peers.size() == 2, "...a wrong one, the right one, and in")
	ann.net.leave()
	await until(func(): return net.peers.size() == 1)
	guests.clear()
	ann.get_parent().queue_free()


func _never_seen() -> void:
	var sent := PackedByteArray()
	for l: Line in heard:
		sent.append_array(l.said)
	var hex := sent.hex_encode()
	check(sent.size() > 10000 and "Ann".to_utf8_buffer().hex_encode() in hex, "(all that went over the lines: %d bytes, names among them)" % sent.size())
	for w: String in [WORD, WORD.to_lower(), "another one", "guess"]:
		for form in [w.to_utf8_buffer(), w.to_utf16_buffer(), w.to_utf32_buffer(), Marshalls.utf8_to_base64(w).to_ascii_buffer(), w.sha256_text().to_ascii_buffer(), w.sha256_buffer(), w.md5_buffer()]:
			if form.hex_encode() in hex:
				check(false, "\"%s\" went over the line" % w)
	check(not WORD.to_utf8_buffer().hex_encode() in hex, "no password ever went over a line, right or wrong")
	check("[host] a wrong password" in logged.said and not WORD in logged.said and not WORD.to_lower() in logged.said and not "another one" in logged.said, "...and none was printed")
