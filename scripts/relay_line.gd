# The game's line to the relay server, kept going while the game itself stands still (Dec 20; Ted: "We still have a lot
# of dropped players").
#
# Why players were dropped: the connection was only looked after between two frames. A game that stood still for some
# seconds (building a big map the first time, the graphics card compiling its shaders for the first picture of it) said
# nothing meanwhile, and the relay gives up on a silent player after 5-8 s. The player's own game noticed a few seconds
# after it came back. Shown by tests/test_relay_drop.gd: a 12 s standstill always ended the connection.
#
# So a small thread looks after the line whenever the main thread hasn't for COVER_AFTER_MS: it answers the relay and
# puts what comes in on a list, in order. Nothing is acted on there: the main thread reads the list at its next poll,
# exactly as if it had all just arrived, so nothing in the game depends on when the thread ran.
# A game that stands still for GIVE_UP_MS has hung: the thread stops covering and the relay lets it go.
extends RefCounted

const RP = preload("res://relay/relay_protocol.gd")
const RelayClient = preload("res://relay/relay_client.gd")

const COVER_AFTER_MS := 60
const THREAD_NAP_MS := 15
const GIVE_UP_MS := 150000
# (How long our own end waits for an answer before it calls the line dead is the relay's DROP_AFTER_MSEC, 20-30 s, in
# relay/relay_protocol.gd; the relay waits as long.)
# Positions sent while the game stood still are old news: past this many waiting, only the newest are kept.
# (Never the reliable messages, channel 0: those are all kept, in order. And never at the host: it checks every step a
# player took, so with some of them missing an honest player's next one looked like a cheat's leap.)
const MAX_LOOSE := 400
const KEEP_LOOSE := 120
# The ping (Dec 26: a far-off player was shown 770 ms). A game answers PING at its next picture, so its slow pictures and
# standstills were counted in: over a line of no length at all, 380 ms for one drawn 2.5 times a second and 700 for one that stood
# still for 2 s at a time. So the line itself answers as well, as the PING comes in: that is the ping shown (ping_to).
# (relay_peer.gd: every message starts with one byte saying what it is. A game that doesn't answer like this is shown as before.)
const PING := 2
const LINE_PONG := 6         # [LINE_PONG, msec u32]


# Drew's client (his files in relay/ are never edited here), counting the packets the system refused to send for the
# log (every drop logged Dec 18-20 while building alone was one of those; since relay v1.1.1 they no longer end the
# connection), and never trying to get back in after a connection broke on its own.
#
# Since relay v1.2.0 the client finds its way back into the room when the relay restarts. After a planned restart
# nothing is lost and the game carries on. After a line that broke, something may have been: Godot's multiplayer can't
# carry on from a lost reliable packet (its path caches no longer agree), so then the game ends as it always did.
class Client extends RelayClient:
	var send_errors := 0

	func _init() -> void:
		resume_after_loss_ms = 0   # (a broken line always loses something: see above)

	func _service() -> Array:
		var ev := _next_event()
		if ev[0] == ENetConnection.EVENT_ERROR:
			send_errors += 1
		return ev

	func _next_event() -> Array:   # (on its own so a test can make it fail)
		return _conn.service(0)

	# Hang up once everything said has been heard at the other end. (Hanging up at once could wipe the last words: the
	# relay forgets what it hasn't read yet from somebody who has gone, and "I'm leaving" was lost half the time.)
	func close_after(ms: int) -> void:
		if is_linked() and _server != null and _server.is_active():
			_server.peer_disconnect_later()
			var end := Time.get_ticks_msec() + ms
			while Time.get_ticks_msec() < end:
				var ev: Array = _service()
				if ev[0] == ENetConnection.EVENT_DISCONNECT:
					break
				if ev[0] == ENetConnection.EVENT_RECEIVE:
					_server.get_packet()   # (too late to matter)
				else:
					OS.delay_msec(2)
		close()


var client: RelayClient = Client.new()
var heard_ms := 0            # when anything last came in (from the relay or through it)
var stood_ms := 0            # the main thread's longest standstill so far...
var stood_at := 0            # ...and when it ended

var _line_ms := {}           # who -> there and back to them in ms, without either game's pictures
var _mx := Mutex.new()       # guards everything here: held for one poll or one send, never longer
var _held: Array = []        # events not read yet
var _loose := 0              # ...how many of them are unreliable ones
var _main_ms := 0            # when the main thread last came by
var _thread: Thread
var _stop := false


# Call after the client has started connecting. (`thread` false: a test of what happens without it.)
func start(thread := true) -> void:
	_main_ms = Time.get_ticks_msec()
	heard_ms = _main_ms
	if thread:
		_thread = Thread.new()
		_thread.start(_cover.bind(self))


# Always called before the line is let go of (relay_peer.gd): a thread must not outlive the game.
func stop() -> void:
	if _thread == null:
		return
	_mx.lock()
	_stop = true
	_mx.unlock()
	if _thread.is_started():
		_thread.wait_to_finish()   # (THREAD_NAP_MS at most)
	_thread = null


static func _cover(line) -> void:
	while true:
		OS.delay_msec(THREAD_NAP_MS)
		line._mx.lock()
		var over: bool = line._stop
		var gap: int = Time.get_ticks_msec() - line._main_ms
		if not over and gap > COVER_AFTER_MS and gap < GIVE_UP_MS:
			line._take()
		line._mx.unlock()
		if over:
			return


# The main thread: everything that has come in since the last call, in order.
func read() -> Array:
	_mx.lock()
	_seen()
	_take()
	var out := _held
	_held = []
	_loose = 0
	_mx.unlock()
	return out


# The main thread, in the middle of something long: the line is looked after, nothing is handed over yet.
func keep_alive() -> void:
	_mx.lock()
	_seen()
	_take()
	_mx.unlock()


func send(to: int, p: PackedByteArray, channel: int, flags: int) -> void:
	_mx.lock()
	client.send(to, p, channel, flags)
	_mx.unlock()


func flush() -> void:
	_mx.lock()
	client.flush()
	_mx.unlock()


# (`words`: something was just said that has to get through first)
const LAST_WORDS_MS := 1200

func close(words := false) -> void:
	stop()
	if words and client is Client:
		client.close_after(LAST_WORDS_MS)
	else:
		client.close()


# There and back to them in msec, by the line alone (`otherwise`: they haven't answered like that).
func ping_to(id: int, otherwise: int) -> int:
	_mx.lock()
	var ms: int = _line_ms.get(id, otherwise)
	_mx.unlock()
	return ms


# How long nothing has come in (msec).
func quiet_ms() -> int:
	return Time.get_ticks_msec() - heard_ms


func _seen() -> void:
	var now := Time.get_ticks_msec()
	if now - _main_ms >= stood_ms:
		stood_ms = now - _main_ms
		stood_at = now
	_main_ms = now


func _take() -> void:
	for ev: Array in client.poll():
		if not ev[0] in ["failed", "closed", "resuming"]:   # (its ending isn't hearing from it)
			heard_ms = Time.get_ticks_msec()
		if ev[0] == "data" and ev[2].size() == 5 and ev[2][0] in [PING, LINE_PONG]:
			if ev[2][0] == LINE_PONG:
				_line_ms[ev[1]] = (Time.get_ticks_msec() & 0xFFFFFFFF) - ev[2].decode_u32(1)
				continue
			var back: PackedByteArray = ev[2].duplicate()   # (and the game answers too, in its own time)
			back[0] = LINE_PONG
			client.send(ev[1], back, 1, 0)
		elif ev[0] == "peer_out":
			_line_ms.erase(ev[1])
		_held.append(ev)
		if ev[0] == "data" and ev[3] != 0:
			_loose += 1
	# A host alone in the room is sent no events at all, only the relay's answers to ENet's pings (two a second): for a
	# host those count too. (Dec 21: "nothing came through for 10987 seconds" was just how long the room had been open.)
	# Not for a joined player: there quiet means the host's game, which the relay's answers say nothing about.
	if client.is_host and client._conn != null and client._conn.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_PACKETS) > 0:
		heard_ms = Time.get_ticks_msec()
	client.flush()
	if _loose > MAX_LOOSE and not client.is_host:
		var kept := []
		for ev: Array in _held:
			if ev[0] == "data" and ev[3] != 0 and _loose > KEEP_LOOSE:
				_loose -= 1
			else:
				kept.append(ev)
		_held = kept
