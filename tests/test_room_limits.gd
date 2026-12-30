# What each player may send the host of a room (scripts/room_limits.gd, room_peer.gd), and what the host does with it.
#   godot --headless -s res://tests/test_room_limits.gd              under a minute, no ports
#   ... -- --measure      only the numbers (how long the host's pictures took), nothing checked
#
# The host is the real game. The guests are the real net_game.gd, each under a stand-in for main.gd. Between them the real
# relay_peer.gd at every end, with the relay itself left out: its line is a list in memory (Line).
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const RelayPeer = preload("res://scripts/relay_peer.gd")
const RelayLine = preload("res://scripts/relay_line.gd")
const Moderation = preload("res://scripts/moderation.gd")

const RELIABLE := 2

# The line to the relay, without a relay.
class Line extends RelayLine:
	var me := 1
	var others := {}          # number -> Line
	var evs: Array = []       # what has come in
	var heard: Array = []     # what we sent: [to, bytes]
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
		heard.append([to, p.duplicate()])
		if others.has(to):
			others[to].evs.append(["data", me, p.duplicate(), channel])

class NoEditor extends RefCounted:
	var online := false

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
	var editor := NoEditor.new()
	var line: Line
	var ended := []           # every online_disconnected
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
	func house_told(_d) -> void: pass
	func ask_password(_wrong) -> void: pass
	func set_bonuses_changed(_l) -> void: pass
	func announce(_t) -> void: pass
	func chat_line(_a, _b = null, _c = null) -> void: pass
	func show_chat(_who, _role, _text, _team) -> void: pass
	func fx(_k, _a) -> void: pass
	func apply_prop_state(_a, _b) -> void: pass

# Counts the engine's errors.
class Errors extends Logger:
	var n := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		n += 1

var failures := 0
var measure := false
var main
var net
var host: RelayPeer
var line: Line
var guests: Array = []
var errors := Errors.new()
var next_id := 1
var longest := 0.0            # the host's longest picture (ms of multiplayer.poll) since it was last set to 0


func _initialize() -> void:
	measure = "--measure" in OS.get_cmdline_user_args()
	OS.add_logger(errors)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	if measure:
		return
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func note(what: String) -> void:
	print("      " + what)


# Turns everybody over once; the host's part is timed. (multiplayer_poll is off: the tree doesn't do it by itself here.)
func picture() -> void:
	var t := Time.get_ticks_usec()
	net.multiplayer.poll()
	longest = maxf(longest, (Time.get_ticks_usec() - t) / 1000.0)
	for g: Guest in guests:
		if g.net.multiplayer.multiplayer_peer != null:
			g.net.multiplayer.poll()
	await process_frame


func until(so: Callable, seconds := 5.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > end:
			return false
		await picture()
	return true


func pictures(n: int) -> void:
	for i in n:
		await picture()


# Somebody is there who hasn't said anything yet.
func stranger() -> int:
	next_id += 1
	line.evs.append(["peer_in", next_id])
	return next_id


func bytes_from(id: int, p: PackedByteArray) -> void:
	line.evs.append(["data", id, p, 0])


func join(who: String) -> Guest:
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
	guests.append(g)
	line.evs.append(["peer_in", next_id])
	await until(func(): return net.peers.has(g.line.me))
	await pictures(5)
	return g


# Everybody leaves, and nothing of the last part is remembered.
func empty_room() -> void:
	for g: Guest in guests:
		line.evs.append(["peer_out", g.line.me])
		line.others.erase(g.line.me)
		if g.net.multiplayer.multiplayer_peer != null:
			g.net.leave()
	await until(func(): return net.peers.size() == 1)
	for g: Guest in guests:
		g.get_parent().queue_free()
	guests.clear()
	net._thrown_out.clear()   # (the second time in one room they'd stay out)
	net._out_of_room.clear()
	await pictures(3)


func gone(id: int) -> bool:
	return not net.peers.has(id) and not id in net.multiplayer.get_peers()


# The one message Godot reads text in before it knows who asks for what: 38 bytes, and then `n` that may be no text at all.
static func text_of(n: int, number := 77) -> PackedByteArray:
	var p := PackedByteArray([1, RELIABLE, 1])
	for i in 32:
		p.append(0x30)
	p.append(0)
	p.append_array(PackedByteArray([number, 0, 0, 0]))   # (Godot looks no further at a number it knows already)
	var text := PackedByteArray()
	text.resize(n)
	text.fill(0xFF)
	p.append_array(text)
	return p


# Bytes of nobody's in particular (what send_bytes sends): Godot hands them on as they are.
static func plain(n: int) -> PackedByteArray:
	var p := PackedByteArray([1, RELIABLE, 3])
	p.resize(3 + n)
	return p


func _run() -> void:
	Moderation.BANS_PATH = "user://bans_test_limits.cfg"
	Moderation.REPORTS_DIR = "user://reports_test_limits"
	main._save_settings()
	main.my_name = "Abe"
	main.next_map_how = main.MapVote.PICK
	main._relay_override = "127.0.0.1:9"
	main._on_host_relay_pressed()
	net = main.net
	multiplayer_poll = false
	host = net.multiplayer.multiplayer_peer
	host._line.close()
	line = Line.new()
	host._line = line
	line.evs = [["joined"], ["room", "ABCDE"]]
	await until(func(): return host.room_code == "ABCDE")
	check(host.room_code == "ABCDE" and net.room_on() == "relay", "a room is open")

	await _long_to_read()
	await _nothing_passed_on()
	await _too_much()
	await _strangers()
	await _building()
	await _why_we_went()
	if not measure:
		await _cut_line()
		await _honest()
		_numbers()
	main.net.leave()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# Messages that take Godot long to read: the host's game goes on, the others are heard, and whoever sent them goes.
func _long_to_read() -> void:
	var ann := await join("Ann")
	var rex := await join("Rex")
	var ann_id: int = ann.line.me
	var rex_id: int = rex.line.me
	await pictures(10)
	errors.n = 0
	longest = 0.0
	var many := 2 if measure else 20
	for i in many:
		bytes_from(rex_id, text_of(7000, 77 + i))
	var pics := [0]
	var heard := [-1]
	var hear := func(id, _p):
		if id == ann_id and heard[0] < 0:
			heard[0] = pics[0]
	net.multiplayer.peer_packet.connect(hear)
	bytes_from(ann_id, plain(2))
	var end := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < end:
		pics[0] += 1
		await picture()
	net.multiplayer.peer_packet.disconnect(hear)
	note("%d messages of 7 KB that are no text: the host's longest picture %.0f ms, %d errors, the next player heard in picture %d" % [many, longest, errors.n, heard[0]])
	check(longest < 250.0, "messages that take long to read don't hold the host up (longest picture %.0f ms)" % longest)
	check(errors.n == 0, "...and fill no log (%d errors)" % errors.n)
	check(heard[0] >= 1 and heard[0] <= 2 and longest < 250.0, "...and the others are heard meanwhile (in picture %d)" % heard[0])
	check(Engine.print_error_messages, "...errors are printed as ever after it")
	if "limits" in host:
		for i in 80:   # on and on: they go
			if gone(rex_id):
				break
			for k in 4:
				bytes_from(rex_id, text_of(6000, 100 + i))
			await pictures(6)
		await until(func(): return gone(rex_id), 2.0)
		check(gone(rex_id) and rex.ended.size() == 1, "whoever keeps it up is put out, and told (%s)" % [rex.ended])
		check(net.peers.has(ann_id), "...nobody else is")
		await pictures(3)
		check(host._waiting.is_empty() and host._at >= host._inbox.size(), "...and nothing of theirs is left lying")
	await empty_room()


# Guests only ever talk to the host: nothing is passed on for them.
func _nothing_passed_on() -> void:
	var ann := await join("Ann")
	var rex := await join("Rex")
	var ann_id: int = ann.line.me
	await pictures(5)
	line.heard.clear()
	for to: int in [0, ann_id]:   # (Godot's own "pass this on": to everybody, to one)
		var p := PackedByteArray([1, RELIABLE, 7, 3, 0, 0, 0, 0])
		p.encode_s32(4, to)
		bytes_from(rex.line.me, p + PackedByteArray([3]) + "pass it on".to_ascii_buffer())
	await pictures(5)
	var tail := "pass it on".to_ascii_buffer()
	var passed := line.heard.filter(func(h): return h[0] == ann_id and h[1].slice(-tail.size()) == tail).size()
	note("messages the host passed on for a guest: %d" % passed)
	check(passed == 0, "the host passes nothing on for a guest (%d)" % passed)
	check(ann.net.multiplayer.get_peers() == PackedInt32Array([1]), "a guest's game knows the host and nobody else (%s)" % [ann.net.multiplayer.get_peers()])
	await empty_room()


# Over the limits: that player goes, at once, and the rest play on.
func _too_much() -> void:
	for how: String in ["one message of 9 KB", "20,000 at once", "3 MB at once"]:
		var ann := await join("Ann")
		var rex := await join("Rex")
		var rex_id: int = rex.line.me
		await pictures(3)
		longest = 0.0
		match how:
			"one message of 9 KB":
				bytes_from(rex_id, plain(9000))
			"20,000 at once":
				for i in 20000:
					bytes_from(rex_id, plain(2))
			_:
				for i in 400:
					bytes_from(rex_id, plain(7600))
		await until(func(): return gone(rex_id), 2.0)
		note("%s: %s, the host's longest picture %.0f ms" % [how, "out" if gone(rex_id) else "still in", longest])
		check(gone(rex_id) and rex.ended.size() == 1, "%s: out, and told so (%s)" % [how, rex.ended])
		check(net.peers.has(ann.line.me), "...everybody else stays")
		await empty_room()


# Whoever hasn't said hello yet.
func _strangers() -> void:
	var a := stranger()
	var b := stranger()
	await pictures(3)
	longest = 0.0
	errors.n = 0
	for i in 1 if measure else 2:
		bytes_from(a, text_of(7000, 77 + i))
		bytes_from(b, text_of(7000, 77 + i))
	var t := Time.get_ticks_msec()
	var cat := await join("Cat")
	note("two who never said hello, 7 or 14 KB each that is no text: the host's longest picture %.0f ms, %d errors, somebody else in after %d ms" % [longest, errors.n, Time.get_ticks_msec() - t])
	check(longest < 250.0, "people who aren't in yet don't hold the host up (%.0f ms)" % longest)
	check(errors.n == 0, "...and fill no log (%d errors)" % errors.n)
	check(net.peers.has(cat.line.me), "...and somebody else can join meanwhile")
	for i in 2:
		bytes_from(a, plain(7000))
	await until(func(): return gone(a), 2.0)
	check(gone(a), "one who sends far more than a hello before joining is put out")
	check(not gone(b), "...the other one isn't")
	line.evs.append(["peer_out", b])
	await empty_room()


# Building together takes big messages, from those who may build.
func _building() -> void:
	var ann := await join("Ann")
	var bob := await join("Bob")
	var bob_id: int = bob.line.me
	net.phase = "building"
	net.build_can = {1: true, ann.line.me: true, bob_id: false}
	net._build_tick(1.0)
	for i in 5:
		bytes_from(ann.line.me, plain(200000))
	await pictures(30)
	check(net.peers.has(ann.line.me), "whoever may build can send big pieces of a map")
	net.phase = "lobby"
	bytes_from(ann.line.me, plain(200000))
	await pictures(30)
	check(net.peers.has(ann.line.me), "...also one that was on its way when the building ended")
	bytes_from(bob_id, plain(200000))
	await until(func(): return gone(bob_id), 2.0)
	check(gone(bob_id), "...whoever only looks can't")
	await empty_room()


# A game that stood still hears "you're out, because..." and the hanging up in one go: the reason is what it shows.
func _why_we_went() -> void:
	const WHY := "The host wanted your chair."
	var ann := await join("Ann")
	net.s_kicked.rpc_id(ann.line.me, WHY)
	host.disconnect_peer(ann.line.me)
	await until(func(): return not ann.ended.is_empty(), 2.0)
	check(ann.ended == ["The host says: " + WHY], "sent away while the game stood still: the real reason is shown (%s)" % [ann.ended])
	var bob := await join("Bob")
	net.s_kicked.rpc_id(bob.line.me, WHY)
	bob.line.evs.append(["closed"])
	await until(func(): return not bob.ended.is_empty(), 2.0)
	check(bob.ended == ["The host says: " + WHY], "...also when the line itself went right after (%s)" % [bob.ended])
	var cat := await join("Cat")
	cat.line.evs.append(["closed"])
	await until(func(): return not cat.ended.is_empty(), 2.0)
	check(cat.ended.size() == 1 and "host's connection was lost" in cat.ended[0], "...and with nothing said, what is known (%s)" % [cat.ended])
	var dan := await join("Dan")
	host.disconnect_peer(dan.line.me)
	await until(func(): return not dan.ended.is_empty(), 2.0)
	check(dan.ended == ["The host removed you from the game."], "...or that the host did it (%s)" % [dan.ended])
	await empty_room()


# A line that ends without a goodbye in the middle of a round.
func _cut_line() -> void:
	var ann := await join("Ann")
	var bob := await join("Bob")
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
	var cut := func(g: Guest) -> void:
		line.others.erase(g.line.me)
		line.evs.append(["peer_out", g.line.me])
	var id: int = ann.line.me
	var rec: Dictionary = net.peers[id]
	rec["heard_at"] = net.now()
	cut.call(ann)
	await pictures(3)
	check(net.peers.has(id) and id in net.multiplayer.get_peers() and net._silent(id), "a line ends in a round: the player's place stands, and the host knows at once that nobody is there")
	var n := errors.n
	line.heard.clear()
	for to in [id, bob.line.me]:
		net.s_announce.rpc_id(to, "Anybody?")
	host._last_ping = 0
	await pictures(3)
	check(errors.n == n and not line.heard.any(func(m): return m[0] == id) and line.heard.any(func(m): return m[0] == bob.line.me), "...what is said to them goes nowhere, and to nobody's harm")
	ann.net._my_place.let_go()   # (as when her game has crashed: the next one finds her place on disk)
	var again := await join("Ann")
	var now_id: int = again.line.me
	check(net.peers.has(now_id) and net.peers[now_id] == rec and not net.peers.has(id) and rec["role"] == "demon" and rec["in_round"], "...back in time, they are who they were")
	await until(func(): return not id in net.multiplayer.get_peers(), 2.0)
	check(gone(id) and net.peers.has(now_id), "...and the old line is let go")
	cut.call(again)
	await pictures(3)
	rec["heard_at"] = net.now() - net.LET_GO_AFTER - 0.5
	rec["last_time"] = rec["heard_at"]
	net._ticked_at = net.now()
	net._tick_silent()
	check(not net.peers.has(now_id) and net._gone.has(rec["secret"]), "not back in time: the round goes on, and the place is kept")
	await until(func(): return gone(now_id), 2.0)
	check(gone(now_id), "...the line goes too")
	var cat := await join("Cat")
	net.peers[cat.line.me]["in_round"] = true
	net.peers[cat.line.me]["loading"] = false
	cut.call(cat)
	await pictures(3)
	check(net.peers.has(cat.line.me), "(another)")
	host._no_line[cat.line.me] -= host.STAYS_MS
	await pictures(3)
	check(gone(cat.line.me), "a line that nobody lets go goes by itself")
	bytes_from(bob.line.me, PackedByteArray([5]))   # (LEFT)
	cut.call(bob)
	await pictures(3)
	check(gone(bob.line.me), "somebody who says goodbye is gone at once")
	net.phase = "lobby"
	net.test_round = false
	net._gone.clear()
	net._clear_remotes()
	net.set_process(true)
	var dan := await join("Dan")
	cut.call(dan)
	await pictures(3)
	check(gone(dan.line.me), "...and so is everybody whose line ends in the lobby")
	await empty_room()


# What games do is never too much. A host that stood still for 140 s: a hundred messages a second from each, all in one go.
func _honest() -> void:
	var ann := await join("Ann")
	var ben := await join("Ben")
	check(net.peers.size() == 3, "two players come in")
	for i in 14000:
		bytes_from(ann.line.me, plain(90))
		bytes_from(ben.line.me, plain(90))
	var got := [0]
	var count := func(_id, _p): got[0] += 1
	net.multiplayer.peer_packet.connect(count)
	await until(func(): return got[0] >= 28000, 8.0)
	net.multiplayer.peer_packet.disconnect(count)
	await pictures(20)
	check(got[0] == 28000, "140 s of messages handed over at once: every one is heard (%d of 28000)" % got[0])
	check(net.peers.has(ann.line.me) and net.peers.has(ben.line.me), "...and nobody goes for it")
	# The same with what a game really says all the time (the host answers for 4,500 of them at once: net_game.gd _asks).
	host.limits.most.ms = 0.0
	for g: Guest in [ann, ben]:   # (some time later: 400 of the 15,000 come back each second)
		host.limits.of(g.line.me).messages[0] = 0.0
	for i in 4000:
		for g: Guest in [ann, ben]:
			g.net.c_state.rpc_id(1, Vector3(i * 0.01, 1.0, 0.0), 0.5, "", false, false, Transform3D.IDENTITY, i / 30.0, -1.0)
	ann.net.c_chat.rpc_id(1, "done", false)
	var took := 0
	longest = 0.0
	while took < 200 and (took == 0 or not host._waiting.is_empty()):
		took += 1
		await picture()
	note("4,000 positions from each at once: %d picture(s), %.0f ms, of which %.1f ms counted as reading for one of them" % [took, longest, host.limits.most.ms])
	check(host.limits.most.ms < 25.0, "reading ordinary messages counts for next to nothing (%.1f ms)" % host.limits.most.ms)   # (a tenth of what is allowed at once: 1 to 2 on a quiet PC, 6 seen on a busy one)
	check(took == 1, "their positions of two minutes are all read in one picture (%d)" % took)
	check(net.peers.has(ann.line.me) and net.peers.has(ben.line.me), "...and nobody goes for that either")
	check(Engine.print_error_messages, "errors are printed as ever")
	Engine.print_error_messages = false
	bytes_from(ann.line.me, plain(5))
	await pictures(3)
	check(not Engine.print_error_messages, "...or not, where that was off already")
	Engine.print_error_messages = true
	await empty_room()


# room_limits.gd by itself, by a clock of our own.
func _numbers() -> void:
	if not ResourceLoader.exists("res://scripts/room_limits.gd"):
		check(false, "there are limits")
		return
	var Limits = load("res://scripts/room_limits.gd")
	var l = Limits.new()
	l.let_in(2)
	var bad := ""
	for ms in range(0, 1200000, 10):   # (twenty minutes of a busy game: 100 messages and 10 KB a second)
		if bad == "":
			bad = l.came(2, 100, ms)
	check(bad == "", "a long busy game is never too much (%s)" % bad)
	check(l.most.messages <= 101 and l.most.message == 100, "...and the log can say how much it was (%s)" % l.most_said())
	# Reading: counted at most by its size, and it runs out again.
	l = Limits.new()
	l.let_in(2)
	check(l.was_read(2, 100, 5000000, 0) == "" and l.of(2).reading[0] < 1.0, "a hiccup of the PC while it reads a small one is nobody's fault")
	l = Limits.new()
	l.let_in(2)
	var n := 0
	while l.was_read(2, 8000, 40000, 0) == "":
		n += 1
	check(n == 6, "a quarter of a second of reading at once is allowed (%d messages of 40 ms)" % n)
	check(l.was_read(2, 8000, 40000, 30000) == "", "...and forgotten after a while")
	l = Limits.new()
	l.let_in(2)
	var s := 0
	while s < 60 and l.was_read(2, 8000, 40000, s * 1000) == "":   # (40 ms of every second)
		s += 1
	check(s < 60, "...and 40 ms of every second is too much for playing (after %d s)" % s)
	# Whoever may build sends whole pieces of a map: far more for them, and for some time after.
	l = Limits.new()
	l.let_in(2)
	l.may_build(2, 0)
	n = 0
	while l.was_read(2, 8000, 40000, 0) == "":
		n += 1
	check(n == 50, "2 s of it for whoever may build (%d messages of 40 ms)" % n)
	l.may_build(2, 0)
	check(l.was_read(2, 8000, 40000, Limits.BUILD_AFTER_MS + 1) == "", "...and what they built is forgotten once they only play")
	n = 1
	while l.was_read(2, 8000, 40000, Limits.BUILD_AFTER_MS + 1) == "":
		n += 1
	check(n == 6, "...when they get as much as everybody (%d messages)" % n)
	# Turns.
	l = Limits.new()
	l.let_in(2)
	l.let_in(3)
	l.was_read(2, 8000, 30000, 0)
	l.was_read(3, 100, 20, 0)
	check(l.waits(2, 0) and not l.waits(3, 0), "whoever takes long to read waits for the next picture, the others don't")
	l.next_picture()
	check(not l.waits(2, 0), "...and then it's their turn again")
	l = Limits.new()
	l.was_read(4, 8000, 45000, 0)
	l.next_picture()
	check(l.waits(5, 0), "those who aren't in yet share their time")
	l.next_picture()
	check(not l.waits(5, 1000), "...and get some more every second")
