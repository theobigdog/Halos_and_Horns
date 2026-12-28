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

const GAME_ID := "halos-and-horns"   # rooms are per game: a Saucer Showdown code won't work here
const PING_EVERY_MS := 1000
const MAX_PACKET := 250 * 1024       # the relay drops anything over 256 KB, Steam anything over 512 KB

enum { GAME = 1, PING = 2, PONG = 3, BYE = 4, LEFT = 5 }

signal room_opened(code: String)

var room_code := ""
var refusal := ""                # why we were turned away, for the menu
var ended := ""                  # why it ended, in words for the player ("" = nothing to add)

var _status := CONNECTION_DISCONNECTED
var _server := false
var _clients := {}               # host: client id -> true
var _kicked := {}                # host: ids we dropped; their packets are ignored
var _inbox: Array = []           # [from, bytes, mode]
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


# Host: how a player who is gone went ("left", or "connection lost, ..."). For the log.
func left_how(id: int) -> String:
	return str(_left.get(id, "?"))


func _forget(id: int) -> void:
	if not _left.has(id):
		_left[id] = "connection lost, last heard %.1f s before" % ((Time.get_ticks_msec() - int(_heard.get(id, 0))) / 1000.0)
	_kicked.erase(id)
	_rtt.erase(id)
	_heard.erase(id)
	if _clients.erase(id):
		peer_disconnected.emit(id)


func _ping_all() -> void:
	if _status != CONNECTION_CONNECTED or Time.get_ticks_msec() - _last_ping < PING_EVERY_MS:
		return
	_last_ping = Time.get_ticks_msec()
	var p := PackedByteArray([PING, 0, 0, 0, 0])
	p.encode_u32(1, _last_ping)
	for id in (_clients.keys() if _server else [1]):
		_send_raw(id, p, TRANSFER_MODE_UNRELIABLE_ORDERED)


func _receive(from: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty() or _kicked.has(from):
		return
	if _server:
		if not _clients.has(from):
			return
		_heard[from] = Time.get_ticks_msec()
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
				_shut_down()
		LEFT:
			if _server:
				_left[from] = "left"
			else:
				_goodbye = true


# ---------- MultiplayerPeer ----------

func _get_available_packet_count() -> int:
	return _inbox.size()


# Godot asks who sent the NEXT packet (and how) before it reads it, so these
# look at the front of the queue, and only _get_packet_script takes it off.
func _get_packet_script() -> PackedByteArray:
	return _inbox.pop_front()[1]


func _get_packet_peer() -> int:
	return _inbox[0][0] if not _inbox.is_empty() else 0


func _get_packet_mode() -> TransferMode:
	return _inbox[0][2] if not _inbox.is_empty() else TRANSFER_MODE_RELIABLE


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
	elif _target == 0:
		for id in _clients:
			_send_raw(id, p, _mode)
	elif _target > 0:
		if _clients.has(_target):
			_send_raw(_target, p, _mode)
	else:
		for id in _clients:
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


func _is_server_relay_supported() -> bool:
	return true   # clients only ever talk to the host, which passes things on


func _set_refuse_new_connections(enable: bool) -> void:
	_refusing = enable


func _is_refusing_new_connections() -> bool:
	return _refusing


# A kick: they're asked to leave (an honest game does), forgotten, and whatever else they send is ignored.
func _disconnect_peer(peer: int, _force: bool) -> void:
	if not _server or not _clients.has(peer):
		return
	_send_raw(peer, PackedByteArray([BYE]), TRANSFER_MODE_RELIABLE)
	_clients.erase(peer)
	_kicked[peer] = true
	_left[peer] = "removed"
	_rtt.erase(peer)
	peer_disconnected.emit(peer)
