# Online play through Drew's relay server (relay/, from drewburr-labs/game-relay).
#
# Godot's multiplayer (all of net_game.gd's @rpc functions) normally runs over
# ENetMultiplayerPeer, which needs the host's address and a forwarded port. This
# is a drop-in MultiplayerPeer that sends the same packets through the relay
# instead: the host opens a room and gets a five-letter code, friends join with
# it, and nobody forwards ports or sees anybody's IP address.
#
# The relay only passes bytes along; it never reads them. The host is still the
# referee, and everything net_game.gd keeps from angels still never leaves the host.
#
# What is the same over Steam (the packet queue, our own first byte, the ping, a kick) is in room_peer.gd.
extends "res://scripts/room_peer.gd"

const RP = preload("res://relay/relay_protocol.gd")
const RelayLine = preload("res://scripts/relay_line.gd")   # (the connection itself, kept going while the game stands still)

const CHANNELS := 3                  # 0 reliable, 1 unreliable in order, 2 unreliable any order

var _line := RelayLine.new()


func place() -> String:
	return "relay"


func host(address: String, port: int, clients: int) -> Error:
	_server = true
	return _started(_line.client.host(address, port, GAME_ID, clients, CHANNELS))


func join(address: String, port: int, code: String) -> Error:
	return _started(_line.client.join(address, port, GAME_ID, code, CHANNELS))


var cover_standstills := true   # (false: a test of what happens without relay_line.gd's thread)

func _started(err: Error) -> Error:
	if err == OK:
		_status = CONNECTION_CONNECTING
		_opened_at = Time.get_ticks_msec()
		_line.start(cover_standstills)
	return err


# Round trip to another player in msec (through the relay), or -1 if not known yet: by the line alone, however slowly either game draws.
func ping_to(id: int) -> int:
	return _line.ping_to(id, _rtt.get(id, -1))


# Ted's #28 (Dec 12): a first join of a big map froze the game long enough for the relay to drop it. During long
# loads main.keep_net_alive() calls this: the relay is serviced (acks, pings) but nothing is acted on; what came in
# waits for the next real poll. (Since Dec 20 relay_line.gd's thread does that by itself for anything long.)
func keep_alive() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	_line.keep_alive()


# Why the relay connection ended goes in the log (Ted, Dec 16: a drop left nothing to go on). A warning,
# so a release build writes it out at once; "quiet" is how long nothing had come in before it. (In the Dec 19 logs
# that number, "heard", counted the ending itself: always about 0, so it said nothing.)
const QUIET_IS_LOST_MS := 4000   # (the relay, or the host through it, says something every second)

func _log_end(ev: Array) -> void:
	var now := Time.get_ticks_msec()
	var quiet := _line.quiet_ms()
	ended = _why_ended(ev[0], quiet)
	push_warning("[relay] %s %s: %s, room %s, %d player(s), connected %d s, quiet for %d ms before, %d failed send(s), longest standstill %.1f s (%d s ago): %s" % [
			ev[0], str(ev.slice(1)), "hosting" if _server else "joined", room_code, _clients.size(),
			(now - _opened_at) / 1000, quiet, int(_line.client.get("send_errors")), _line.stood_ms / 1000.0,
			(now - _line.stood_at) / 1000, ended if ended != "" else "-"])


# The relay hangs up on a joined player for one reason only: the host's own connection to it has ended (or the relay
# itself is shut down). A line that died is noticed by our own end, after a long quiet.
func _why_ended(what: String, quiet: int) -> String:
	if what == "resumed":
		return "The relay server restarted, and some of the game was lost on the way, so it ended. %s" % [
				"Host again to get a new room code." if _server else "You can join again when the host hosts again."]
	if what != "closed":
		return ""
	if _goodbye:
		return "The host left the game."
	if quiet >= QUIET_IS_LOST_MS:
		return "The connection was lost: nothing came through for %d seconds. (The internet at one end, or the relay server.) %s" % [
				roundi(quiet / 1000.0), "Host again to get a new room code." if _server else "You can join again with the same code."]
	if _server:
		return "The relay server closed the room. (It may have been restarted.) Host again to get a new room code."
	return "The host's connection was lost, so the game ended."


# How long nothing at all has come in (msec): the screen can say so before the line is given up on.
func quiet_ms() -> int:
	return _line.quiet_ms() if _status == CONNECTION_CONNECTED else 0


func _poll() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	_next_picture()
	if _over:
		_shut_down()
		return
	var stood := _line.stood_ms
	var evs := _line.read()
	if _line.stood_ms > maxi(stood, 3000):
		push_warning("[relay] this game stood still for %.1f s (the line to the relay was kept going)" % (_line.stood_ms / 1000.0))
	for ev: Array in evs:
		if _over:
			break
		if ev[0] in ["refused", "failed", "closed"] or ev == ["resumed", false]:
			_log_end(ev)
		match ev[0]:
			"room":
				room_code = ev[1]
				room_opened.emit(room_code)
			"joined":
				_status = CONNECTION_CONNECTED
				if not _server:
					peer_connected.emit(1)
			"peer_in":
				if _clients.has(ev[1]):
					pass   # (never announce a player twice: Godot would forget what it knew about them)
				elif _refusing:
					_send_raw(ev[1], PackedByteArray([BYE]), TRANSFER_MODE_RELIABLE)
					_kicked[ev[1]] = true
				else:
					_clients[ev[1]] = true
					_heard[ev[1]] = Time.get_ticks_msec()
					peer_connected.emit(ev[1])
			"peer_out":
				_forget(ev[1])
			"data":
				_receive(ev[1], ev[2])
			"resuming":   # (the relay is restarting: what we send waits; Godot sees nothing)
				push_warning("[relay] the relay server is restarting; getting back into room %s" % room_code)
			"resumed":
				if ev[1]:
					push_warning("[relay] back in room %s, nothing lost" % room_code)
				else:
					_shut_down()   # (something may be lost, which Godot's multiplayer can't carry on from: relay_line.gd)
			"refused":
				refusal = _refusal_text(ev[1], ev[2])
				_shut_down()
			"failed", "closed":
				_end_once_read()
	_ping_all()
	_line.flush()


# The host always names one player. (The relay's own "to everyone" would also
# reach kicked players and anyone the relay let in before we heard about them.)
func _send_raw(to: int, p: PackedByteArray, how: int) -> void:
	var ch := 0
	var flags := ENetPacketPeer.FLAG_RELIABLE
	if how == TRANSFER_MODE_UNRELIABLE_ORDERED:
		ch = 1
		# (over about 1.3 KB, positions for nine players or more, ENet cuts a packet up, and sends the pieces RELIABLY
		# unless told otherwise: one lost piece held up every position after it)
		flags = ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT
	elif how == TRANSFER_MODE_UNRELIABLE:
		ch = 2
		flags = ENetPacketPeer.FLAG_UNSEQUENCED
	_line.send(to, p, ch, flags)


func _get_unique_id() -> int:
	return 1 if _server else maxi(_line.client.my_id, 0)


# (A kick is only a request here: the relay can't throw someone out of a room. room_peer.gd's _disconnect_peer.)

# Leaving on purpose: say so first (the relay passes it on before it tells anyone we've gone).
func _close() -> void:
	var hearers: Array = _clients.keys() if _server else [1]
	var tell := _status == CONNECTION_CONNECTED and not hearers.is_empty()
	if tell:
		for id in hearers:
			_send_raw(id, PackedByteArray([LEFT]), TRANSFER_MODE_RELIABLE)
	_line.close(tell)
	_shut_down()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _line != null:
		_line.stop()   # (never left running behind a peer that's gone)


func _shut_down() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	_line.close()
	_status = CONNECTION_DISCONNECTED
	_empty()
	for id in _clients:
		peer_disconnected.emit(id)
	_clients.clear()


func _refusal_text(why: int, text: String) -> String:
	match why:
		RP.Refusal.OUTDATED:
			return "This version of the game can't use the relay server. Update the game."
		RP.Refusal.NO_SUCH_ROOM:
			return "No game with that room code. Check the code with the host."
		RP.Refusal.ROOM_FULL:
			return "That game is full."
		RP.Refusal.RELAY_FULL:
			return "The relay server is full right now. Try again in a bit."
		RP.Refusal.TOO_MANY_TRIES:
			return "Too many wrong room codes. Wait a minute and try again."
	return text if text != "" else "The relay server turned us away."
