# A player whose game stands still (a big map being built, shaders being compiled) keeps their place in the room, a
# packet the system won't send doesn't end the connection, and when a connection does end everyone is told why.
# (Ted, Dec 20: "We still have a lot of dropped players.") And when the relay itself restarts, the game carries on.
# Real connections through a relay on this PC.
#   godot --headless -s res://tests/test_relay_drop.gd              about 40 s
#   ... -- --uncovered     the standstill without relay_line.gd's thread, as it was before: shows the drop
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const RelayServer = preload("res://relay/relay_server.gd")
const RelayPeer = preload("res://scripts/relay_peer.gd")
const RelayLine = preload("res://scripts/relay_line.gd")

const STILL_MS := 12000   # (the relay gives up on a silent player after 5-8 s)
const KEY := "the relay key for this test run"   # (a relay that takes over needs the same one)

var failures := 0
var server := RelayServer.new()
var port := 0
var _serving := true
var _thread := Thread.new()
var _bag := Mutex.new()
var _pause_until := 0   # the relay itself says nothing till then (a line that is really gone)


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _serve() -> void:
	while _serving:
		_bag.lock()
		if Time.get_ticks_msec() >= _pause_until:
			server.poll()
		_bag.unlock()
		OS.delay_msec(2)


func _peer(covered := true) -> RelayPeer:
	var p := RelayPeer.new()
	p.cover_standstills = covered
	return p


# Turns everyone here over until `cond` holds, up to `ms`.
func _until(peers: Array, cond: Callable, ms := 4000) -> bool:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		for p in peers:
			p.poll()
		if cond.call():
			return true
		await process_frame
	return false


func _say(p: RelayPeer, to: int, text: String, mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE) -> void:
	p.set_target_peer(to)
	p.transfer_mode = mode
	p.put_packet(text.to_utf8_buffer())


func _hear(p: RelayPeer) -> Array:
	var out := []
	while p.get_available_packet_count() > 0:
		out.append(p.get_packet().get_string_from_utf8())
	return out


# A host and a player in a room: [host, player].
func _room(covered := true) -> Array:
	var host := _peer(covered)
	host.host("127.0.0.1", port, 4)
	await _until([host], func(): return host.room_code != "")
	var player := _peer(covered)
	player.join("127.0.0.1", port, host.room_code)
	await _until([host, player], func(): return player.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and host._clients.size() == 1)
	return [host, player]


func _connected(p: RelayPeer) -> bool:
	return p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _run() -> void:
	server.quiet = true
	server.key = KEY.to_utf8_buffer()
	server.start(0, "127.0.0.1")
	port = server.conn.get_local_port()
	_thread.start(_serve)

	if "--uncovered" in OS.get_cmdline_user_args():
		var old: Array = await _room(false)
		OS.delay_msec(STILL_MS)
		var gone := await _until(old, func(): return not _connected(old[0]) or not _connected(old[1]), 40000)
		print("without the thread, a %d s standstill: %s" % [STILL_MS / 1000, "dropped" if gone else "still in"])
		_finish()
		return

	# Both games stand still at once (this thread sleeps): nobody is dropped, and what was said meanwhile is all there,
	# in order.
	var room: Array = await _room()
	var host: RelayPeer = room[0]
	var player: RelayPeer = room[1]
	var id := player.get_unique_id()
	for i in 5:
		_say(player, 1, "before %d" % i)
	OS.delay_msec(STILL_MS)
	var got := []
	await _until(room, func():
		got.append_array(_hear(host))
		return got.size() >= 5)
	check(_connected(host) and _connected(player), "a %d s standstill at both ends: still in the room" % (STILL_MS / 1000))
	check(got == ["before 0", "before 1", "before 2", "before 3", "before 4"], "...and nothing said was lost or out of order (%s)" % str(got))
	_say(host, id, "hello again")
	var back := []
	await _until(room, func():
		back.append_array(_hear(player))
		return not back.is_empty())
	check(back == ["hello again"], "...and they can still talk")
	check(player._line.stood_ms >= STILL_MS, "...and the standstill is on record for the log (%.1f s)" % (player._line.stood_ms / 1000.0))

	# A host who keeps sending positions to a player whose game stands still: the player keeps only the newest of them.
	var flood := Thread.new()
	flood.start(func():
		for i in 1500:
			host._line.send(id, PackedByteArray([1, 0]) + ("pos %d" % i).to_utf8_buffer(), 1, 0)
			host._line.keep_alive()
			OS.delay_msec(1)
		host._line.send(id, PackedByteArray([1, 2]) + "kept".to_utf8_buffer(), 0, ENetPacketPeer.FLAG_RELIABLE)
		host._line.keep_alive())
	OS.delay_msec(6000)
	flood.wait_to_finish()
	await _until(room, func(): return player.get_available_packet_count() > 0)
	await _until(room, func(): return false, 300)
	got = _hear(player)
	var loose := got.filter(func(t): return t.begins_with("pos"))
	check(loose.size() <= RelayLine.MAX_LOOSE and not loose.is_empty() and "kept" in got, "old positions don't pile up (%d kept of 1500), a real message does come through" % loose.size())

	# Windows won't send some packets ("Sending failed!"): nothing ends.
	var flaky := _peer()
	var bad := Flaky.new()
	flaky._line.client = bad
	flaky.join("127.0.0.1", port, host.room_code)
	await _until([host, flaky], func(): return _connected(flaky))
	bad.fail_next = 50
	await _until([host, flaky], func(): return bad.fail_next == 0)
	_say(flaky, 1, "still here")
	got = []
	await _until([host, flaky], func():
		got.append_array(_hear(host))
		return "still here" in got)
	check(_connected(flaky) and bad.send_errors == 50 and "still here" in got, "50 packets the system wouldn't send: still in the room")

	# Leaving on purpose: the host's log says so.
	var fid := flaky.get_unique_id()
	flaky.close()
	await _until([host], func(): return not host._clients.has(fid))
	check(host.left_how(fid) == "left", "a player who leaves is logged as leaving (%s)" % host.left_how(fid))

	# A player who vanishes without a word (a crash, the power): the log says the connection was lost.
	var lost := _peer(false)
	lost.join("127.0.0.1", port, host.room_code)
	await _until([host, lost], func(): return _connected(lost) and host._clients.has(lost.get_unique_id()))
	var lid := lost.get_unique_id()
	await _until([host], func(): return not host._clients.has(lid), 40000)
	check(host.left_how(lid).begins_with("connection lost"), "one who vanishes is logged as lost (%s)" % host.left_how(lid))
	lost.close()

	# The host leaves: the player is told so.
	host.close()
	await _until([player], func(): return not _connected(player))
	check(player.ended == "The host left the game.", "the host leaves: \"%s\"" % player.ended)

	# The host vanishes: the relay ends the room, and the player isn't told the host left.
	room = await _room()
	host = room[0]
	player = room[1]
	_bag.lock()
	(server._peers[server._rooms[host.room_code]["host"]] as ENetPacketPeer).peer_disconnect()   # (as the relay sees a host time out)
	_bag.unlock()
	await _until([host, player], func(): return not _connected(player), 8000)
	check("host's connection was lost" in player.ended, "the host's line goes: \"%s\"" % player.ended)
	host.close()

	# The line itself goes dead: noticed in the end, and said plainly.
	room = await _room()
	player = room[1]
	(player._line.client._server as ENetPacketPeer).set_timeout(32, 5000, 6000)   # (not the full 20 s)
	_bag.lock()
	_pause_until = Time.get_ticks_msec() + 15000
	_bag.unlock()
	await _until([player], func(): return not _connected(player), 14000)
	check(player.ended.begins_with("The connection was lost: nothing came through for"), "a dead line: \"%s\"" % player.ended)
	room[0].close()
	_bag.lock()
	_pause_until = 0
	_bag.unlock()

	# A host alone in the room (Ted, Dec 21): the relay's answers count as hearing from it, so the message is right both
	# when the relay closes the room and when the line goes dead.
	for dead: bool in [false, true]:
		var alone := _peer()
		alone.host("127.0.0.1", port, 4)
		await _until([alone], func(): return alone.room_code != "")
		await _until([alone], func(): return false, RelayPeer.QUIET_IS_LOST_MS + 1500)
		check(_connected(alone) and alone.quiet_ms() < 2000, "a host alone still hears the relay (%d ms ago)" % alone.quiet_ms())
		_bag.lock()
		if dead:
			(alone._line.client._server as ENetPacketPeer).set_timeout(32, 5000, 6000)
			_pause_until = Time.get_ticks_msec() + 15000
		else:
			(server._peers[server._rooms[alone.room_code]["host"]] as ENetPacketPeer).peer_disconnect()
		_bag.unlock()
		await _until([alone], func(): return not _connected(alone), 14000)
		check(alone.ended.begins_with("The connection was lost" if dead else "The relay server closed the room") and "Host again" in alone.ended,
				"alone, %s: \"%s\"" % ["a dead line" if dead else "the relay closes the room", alone.ended])
		alone.close()

	# The relay restarts (relay v1.2.0): it hands the room over to the next one, nothing is lost, and Godot never hears
	# of it. What's said while it happens arrives afterwards.
	_bag.lock()
	_pause_until = 0   # (the dead line above left the relay paused)
	_bag.unlock()
	room = await _room()
	host = room[0]
	player = room[1]
	id = player.get_unique_id()
	var code := host.room_code
	var dropped := []
	for p: RelayPeer in room:
		p.peer_disconnected.connect(func(who: int): dropped.append(who))
	_say(player, 1, "before the restart")
	_bag.lock()
	server.begin_stop()
	_bag.unlock()
	await _until(room, func(): return server.is_stopped(), 8000)
	_bag.lock()
	server.stop()
	server = _new_relay()
	_bag.unlock()
	_say(player, 1, "during the restart")
	got = []
	await _until(room, func():
		got.append_array(_hear(host))
		return got.size() >= 2, 8000)
	check(_connected(host) and _connected(player) and dropped.is_empty() and host.room_code == code, "the relay restarts: still in room %s, nobody dropped (%s)" % [code, str(dropped)])
	check(got == ["before the restart", "during the restart"], "...and what was said before and during it arrives, in order (%s)" % str(got))
	_say(host, id, "still with us")
	back = []
	await _until(room, func():
		back.append_array(_hear(player))
		return not back.is_empty())
	check(back == ["still with us"] and player.get_unique_id() == id, "...and they talk on, the player with the same id")

	# A restart where not everything got through: Godot's multiplayer can't carry on from that, so the game ends, and
	# says why.
	_bag.lock()
	var relay_room: Dictionary = server._rooms.get(code, {})
	if not relay_room.is_empty():
		relay_room["pausing"] = {relay_room["host"]: 1}   # (as if the host never said it had stopped sending)
		server._hand_over(code)
	_bag.unlock()
	check(not relay_room.is_empty(), "...the room is still on the relay for the next part")
	await _until(room, func(): return not _connected(host) and not _connected(player), 8000)
	check(host.ended.begins_with("The relay server restarted, and some of the game was lost") and "Host again" in host.ended, "lost in a restart, the host: \"%s\"" % host.ended)
	# (a player who gets back a moment after the host has ended the room is turned away by the relay instead: that reason is in
	# `refusal`, and the menu shows it first. Which of the two it is depends on who gets back first, and both are true.)
	var told: String = NetGame._relay_trouble(player, "")
	check(told.begins_with("The relay server restarted, and some of the game was lost") or told == "That game has ended.", "...and the player: \"%s\"" % told)
	_finish()


# A relay in place of the one that stopped: same port, same key.
func _new_relay() -> RelayServer:
	var relay := RelayServer.new()
	relay.quiet = true
	relay.key = KEY.to_utf8_buffer()
	relay.start(port, "127.0.0.1")
	return relay


func _finish() -> void:
	_serving = false
	_thread.wait_to_finish()
	server.stop()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


class Flaky extends RelayLine.Client:
	var fail_next := 0

	func _next_event() -> Array:
		if fail_next > 0:
			fail_next -= 1
			return [ENetConnection.EVENT_ERROR, null, 0, 0]
		return super()
