# A game with a room code: what the relay's peer (relay_peer.gd) and Steam's (steam_peer.gd) have in common. net_game.gd
# asks `is RoomPeer` once and needn't care which of the two it is.
#
# A drop-in MultiplayerPeer: all of net_game.gd's @rpc functions run through it. Players only ever talk to the host, which
# passes things on, and nobody sees anybody's address. The host is still the referee.
#
# Every payload starts with one byte saying what it is:
#   GAME [GAME, transfer mode, Godot's packet...]
#   PING [PING, msec u32]   PONG [PONG, msec u32]   (our own ping: from game to game. 6 is something each kind has for
#        itself: the relay's line answering a PING sooner than the game does, relay_line.gd, and Steam's HELLO)
#   BYE  [BYE]              host -> client: you've been kicked, please leave
#   LEFT [LEFT]             "I'm leaving on purpose" (the last thing said), so the others can tell it from a drop
extends MultiplayerPeerExtension

const RoomLimits = preload("res://scripts/room_limits.gd")
const Probe = preload("res://scripts/frame_probe.gd")

const GAME_ID := "halos-and-horns"   # rooms are per game: a Saucer Showdown code won't work here
const PING_EVERY_MS := 1000
const MAX_PACKET := 250 * 1024       # the relay drops anything over 256 KB, Steam anything over 512 KB
const STAYS_MS := 15000              # (net_game.gd LET_GO_AFTER, which is up first: a first guess)

enum { GAME = 1, PING = 2, PONG = 3, BYE = 4, LEFT = 5 }

signal room_opened(code: String)
signal too_much(id: int, what: String)   # host: they went over a limit. Nothing more of theirs is read; net_game.gd puts them out

var room_code := ""
var refusal := ""                # why we were turned away, for the menu
var ended := ""                  # why it ended, in words for the player ("" = nothing to add)

var _status := CONNECTION_DISCONNECTED
var _server := false
var _clients := {}               # host: client id -> true
var stays := Callable()          # host: (id) -> bool: is somebody whose line has just ended still a player for a moment? (net_game.gd)
var _no_line := {}               # host: ...those who are: id -> since when (msec). What is sent to them goes nowhere
var _kicked := {}                # host: ids we dropped; their packets are ignored
var _inbox: Array = []           # [from, bytes, mode]
var _at := 0                     # ...which of them is next
var _waiting: Array = []         # host: the ones that wait for the next picture (room_limits.gd)
var _shut := {}                  # host: ids over a limit, till they are put out
var _over := false               # joined: it has ended, but what came in before that hasn't been read yet
var _target := 0
var _mode := TRANSFER_MODE_RELIABLE
var _channel := 0
var _refusing := false
var _rtt := {}                   # peer id -> msec
var _last_ping := 0
var _opened_at := 0
var _goodbye := false            # joined: the host said it was leaving
var _left := {}                  # host: client id -> how it went, for the log (left_how)
var _heard := {}                 # host: client id -> when it last said anything (msec)
var limits := RoomLimits.new()   # host: how much each of them may send
var _reading := 0                # host: whose packet Godot is reading (0: none)...
var _read_size := 0
var _read_from := 0              # ...since when (usec)...
var _prints := true              # ...and whether errors are printed otherwise


# ---------- what each kind has its own of ----------

# What the room is on, for the log and the menu.
func place() -> String:
	return ""


# One of our payloads to one player. (The host always names one player.)
func _send_raw(_to: int, _p: PackedByteArray, _how: int) -> void:
	pass


# In the middle of something long: the line is looked after, nothing is acted on.
func keep_alive() -> void:
	pass


# How long nothing at all has come in (msec): the screen can say so before the line is given up on.
func quiet_ms() -> int:
	return 0


func _shut_down() -> void:
	pass


# ---------- the same for both ----------

# Round trip to another player in msec, or -1 if not known yet.
func ping_to(id: int) -> int:
	return _rtt.get(id, -1)


# The same, till their game itself answered and ours read it: as long as something said takes to be seen there and be heard of here.
func answer_from(id: int) -> int:
	return _rtt.get(id, -1)


# The Steam account at the other end, as Steam itself says (0: there is none, or nobody knows). Never print it.
func account_of(_id: int) -> int:
	return 0


# What Steam calls whoever has that account ("": there is none, or it hasn't said yet).
func name_of(_id: int) -> String:
	return ""


# Host: how a player who is gone went ("left", or "connection lost, ..."). For the log.
func left_how(id: int) -> String:
	return str(_left.get(id, "?"))


# Host: their line has ended.
func _forget(id: int) -> void:
	var lost := not _left.has(id) and not _shut.has(id)
	if not _left.has(id):
		_left[id] = "connection lost, last heard %.1f s before" % ((Time.get_ticks_msec() - int(_heard.get(id, 0))) / 1000.0)
	_rtt.erase(id)
	if lost and _clients.has(id) and stays.is_valid() and stays.call(id):
		_no_line[id] = Time.get_ticks_msec()
	else:
		_gone_now(id)


func _gone_now(id: int) -> void:
	_kicked.erase(id)
	_shut.erase(id)
	_heard.erase(id)
	_no_line.erase(id)
	limits.forget(id)
	if _clients.erase(id):
		peer_disconnected.emit(id)


# Host: those there is a line to.
func _with_line() -> Array:
	return _clients.keys().filter(func(id: int) -> bool: return not _no_line.has(id))


func _ping_all() -> void:
	if _status != CONNECTION_CONNECTED or Time.get_ticks_msec() - _last_ping < PING_EVERY_MS:
		return
	_last_ping = Time.get_ticks_msec()
	var p := PackedByteArray([PING, 0, 0, 0, 0])
	p.encode_u32(1, _last_ping)
	for id in (_with_line() if _server else [1]):
		_send_raw(id, p, TRANSFER_MODE_UNRELIABLE_ORDERED)


func _receive(from: int, bytes: PackedByteArray) -> void:
	if _kicked.has(from) or _shut.has(from):
		return
	if _server:
		if not _clients.has(from):
			return
		_heard[from] = Time.get_ticks_msec()
		var much := limits.came(from, bytes.size(), _heard[from])
		if much != "":
			_shut_out(from, much)
			return
	if bytes.is_empty():
		return
	match bytes[0]:
		GAME:
			if bytes.size() > 2 and _status == CONNECTION_CONNECTED:
				_inbox.append([from, bytes.slice(2), bytes[1]])
		PING:
			if bytes.size() == 5:
				bytes[0] = PONG
				_send_raw(from, bytes, TRANSFER_MODE_UNRELIABLE_ORDERED)
		PONG:
			if bytes.size() == 5:
				_rtt[from] = (Time.get_ticks_msec() & 0xFFFFFFFF) - bytes.decode_u32(1)
		BYE:
			if not _server:
				refusal = "The host removed you from the game."
				_end_once_read()
		LEFT:
			if _server:
				_left[from] = "left"
			else:
				_goodbye = true


# Joined: that was the end of it. What came in before it is read first: why we were sent away, for one.
func _end_once_read() -> void:
	if _status == CONNECTION_CONNECTED and not _server and _next():
		_over = true   # (_poll ends it)
	else:
		_shut_down()


# ---------- reading ----------
# Godot reads everything that has come in at each picture, in the order it came. At the host whoever's messages take long to read
# waits for the next picture, and everybody else goes on (room_limits.gd).

# Host: over a limit. Said once, and acted on in net_game.gd once Godot is done here.
func _shut_out(id: int, what: String) -> void:
	if _clients.has(id) and not _shut.has(id):
		_shut[id] = true
		too_much.emit(id, what)


# Each _poll starts with this.
func _next_picture() -> void:
	Probe.note("messages")
	done_reading()
	limits.next_picture()
	for id: int in _no_line.keys():
		if Time.get_ticks_msec() - int(_no_line[id]) > STAYS_MS:
			_gone_now(id)
	if not _waiting.is_empty():
		_inbox = _waiting + _inbox.slice(_at)
		_waiting = []
		_at = 0


# Is there one to read now? _at is where it is then. (What is left of somebody who is gone, or over a limit, is passed over.)
func _next() -> bool:
	while _at < _inbox.size():
		if not _server:
			return true
		var from: int = _inbox[_at][0]
		if _clients.has(from) and not _shut.has(from):
			if not limits.waits(from, Time.get_ticks_msec()):
				return true
			_waiting.append(_inbox[_at])
		_at += 1
	if _at > 0:
		_inbox.clear()
		_at = 0
	return false


# Host: Godot has read what it took, and from here on it is our own work (net_game.gd _asks), or the next one's turn.
# While it reads it prints nothing: it has an error for every letter that isn't one.
func done_reading() -> void:
	if _reading == 0:
		return
	var took := Time.get_ticks_usec() - _read_from
	var id := _reading
	_reading = 0
	Engine.print_error_messages = _prints
	var much := limits.was_read(id, _read_size, took, Time.get_ticks_msec())
	if much != "":
		_shut_out(id, much)


func _empty() -> void:
	done_reading()
	_inbox.clear()
	_waiting.clear()
	_no_line.clear()
	_at = 0


# ---------- MultiplayerPeer ----------

func _get_available_packet_count() -> int:
	done_reading()
	return _inbox.size() - _at if _next() else 0


# Godot asks who sent the NEXT packet (and how) before it reads it, so these
# look at the one that is next, and only _get_packet_script goes on to the one after it.
func _get_packet_script() -> PackedByteArray:
	done_reading()
	if not _next():
		return PackedByteArray()
	var next: Array = _inbox[_at]
	_at += 1
	if _server:
		_reading = next[0]
		_read_size = next[1].size()
		_prints = Engine.print_error_messages
		Engine.print_error_messages = false
		_read_from = Time.get_ticks_usec()
	return next[1]


func _get_packet_peer() -> int:
	return _inbox[_at][0] if _at < _inbox.size() else 0


func _get_packet_mode() -> TransferMode:
	return _inbox[_at][2] if _at < _inbox.size() else TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return 0   # we don't use Godot's custom channels


func _put_packet_script(buffer: PackedByteArray) -> Error:
	if _status != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if buffer.size() > MAX_PACKET:
		push_error("%s: a %d-byte packet is too big to send (limit %d)" % [place(), buffer.size(), MAX_PACKET])
		return ERR_OUT_OF_MEMORY
	var p := PackedByteArray([GAME, _mode])
	p.append_array(buffer)
	if not _server:
		_send_raw(1, p, _mode)
	elif _target > 0:
		if _clients.has(_target) and not _no_line.has(_target):
			_send_raw(_target, p, _mode)
	else:
		for id in _with_line():   # (0: everybody; less: everybody but one)
			if id != -_target:
				_send_raw(id, p, _mode)
	return OK


func _get_max_packet_size() -> int:
	return MAX_PACKET


func _set_transfer_mode(mode: TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> TransferMode:
	return _mode


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_target_peer(peer: int) -> void:
	_target = peer


func _is_server() -> bool:
	return _server


func _get_connection_status() -> ConnectionStatus:
	return _status


# (Godot's own passing on from player to player, not Drew's relay)
func _is_server_relay_supported() -> bool:
	return false   # clients only ever talk to the host, and what the others hear is what net_game.gd tells them


func _set_refuse_new_connections(enable: bool) -> void:
	_refusing = enable


func _is_refusing_new_connections() -> bool:
	return _refusing


# A kick: they're asked to leave (an honest game does), forgotten, and whatever else they send is ignored.
func _disconnect_peer(peer: int, _force: bool) -> void:
	if not _server or not _clients.has(peer):
		return
	if not _no_line.erase(peer):
		_send_raw(peer, PackedByteArray([BYE]), TRANSFER_MODE_RELIABLE)
	_clients.erase(peer)
	_kicked[peer] = true
	_shut.erase(peer)
	_left[peer] = "removed"
	_rtt.erase(peer)
	limits.forget(peer)
	peer_disconnected.emit(peer)
