# Online play over Steam's free relay: a player still hosts and is still the referee, and Steam carries the packets.
#
# A room is a Steam lobby that carries our game id, the build and a five-letter code. Joining = searching every lobby in the
# world for that code, going into it, and connecting to its owner. The host lets in nobody who isn't in the lobby.
# ANYBODY can read what a lobby says: never a role, a name, or anything about a round.
#
# Steam won't connect an account to itself, so on one PC two games can only talk by plain address (host_at, join_at):
# the same lines without the lobby and without the relay. Only the tests use that.
#
# A game that stands still needs no help here (relay_line.gd's thread): Steam's own keeps the line up and what comes in
# waits. What is the same through Drew's relay is in room_peer.gd. Ours alone:
#   HELLO [HELLO, id u32]   host -> client: you're in, and this is your number
extends "res://scripts/room_peer.gd"

const SteamApi = preload("res://scripts/steam_api.gd")
const RP = preload("res://relay/relay_protocol.gd")
const RelayLine = preload("res://scripts/relay_line.gd")

const HELLO := 6

# Valve's numbers (steamnetworkingtypes.h, isteammatchmaking.h).
const OK_RESULT := 1
const NO_CONNECTION := 3
const NO_ROOM_NOW := 25           # (its queue is full: k_EResultLimitExceeded)
const RELIABLE := 8
enum Line { CONNECTING = 1, FINDING_ROUTE = 2, CONNECTED = 3, CLOSED_THERE = 4, BROKEN = 5 }
const LOBBY_UNLISTED := 3         # found by a search, but friends' lists don't offer it: whoever has the code comes in
const EXACTLY := 0
const WORLDWIDE := 3
const READY := 100                # k_ESteamNetworkingAvailability_Current
const ENTERED := 1
const LOBBY_GONE := 2
const LOBBY_FULL := 4

# Why we hung up, for the other end (1000 to 1999 are the game's own).
enum End { LEFT = 1001, KICKED = 1002, FULL = 1003, STRANGER = 1004 }

const SPARE_SEATS := 8            # Steam doesn't find a full lobby at all, so ours never is: the host says "full" itself
const LOOK_FOR_MS := 10000        # a new lobby takes a second or two to be found
const LOOK_AGAIN_MS := 1000
const ANSWER_MS := 20000          # how long Steam may take over a lobby
const KNOCK_MS := 10000           # how long the host waits for Steam to say that somebody is in the lobby
const PAPERS_MS := 10000          # how long we wait for Steam to be ready before connecting all the same
const LAST_WORDS_MS := 1200
const QUIET_IS_LOST_MS := 4000
const AT_ONCE := 256

# (these are only ever set by tests)
var steam: Object = null          # a stand-in for the plugin
var give_up_ms := RelayLine.GIVE_UP_MS   # a game that says nothing for this long has hung
var look_for_ms := LOOK_FOR_MS
var knock_ms := KNOCK_MS
var answer_ms := ANSWER_MS

var _events: Array = []           # what Steam told us: acted on in _poll, never inside its own signal
var _by_address := false
var _build := ""
var _seats := 0                   # host: how many players can join
var _my_id := 0
var _lobby := 0
var _entered := false
var _asked_at := 0                # joining: the last search...
var _asking := false              # ...hasn't been answered yet
var _listen := 0                  # host: where they knock
var _calling = null               # joining: the host's Steam id or address, till we connect to it (_connect)
var _conn := 0                    # joined: our line to the host
var _lines := {}                  # player id -> their line
var _ids := {}                    # host: line -> player id (0: let in, not through yet)
var _knocking := {}               # host: line -> [Steam id, since when]
var _later := {}                  # line -> messages that must arrive, for which Steam had no room yet
var _newest := {}                 # line -> the number of the newest message "in order"
var _over := false                # it has ended, but what came in before that hasn't been read yet
var _heard_at := 0                # joined: when the host last said anything
var _polled_at := 0
var _stood_ms := 0
var _failed_sends := 0


func place() -> String:
	return "Steam"


# ---------- opening and joining ----------

func host(build: String, players: int) -> Error:
	if not _begin(true, players):
		return ERR_UNAVAILABLE
	_build = build
	_listen = steam.createListenSocketP2P(0, {})
	if _listen == 0:
		return _cant("Steam couldn't open a game. Try again in a bit.")
	steam.createLobby(LOBBY_UNLISTED, players + 1 + SPARE_SEATS)
	return OK


# By plain address ("127.0.0.1:27916").
func host_at(at: String, players: int) -> Error:
	if not _begin(true, players):
		return ERR_UNAVAILABLE
	_by_address = true
	_listen = steam.createListenSocketIP(at, {})
	if _listen == 0:
		return _cant("Steam couldn't listen at %s." % at)
	_events.append(["open"])
	return OK


func join(code: String) -> Error:
	if not _begin(false):
		return ERR_UNAVAILABLE
	room_code = code
	_look()
	return OK


func join_at(at: String) -> Error:
	if not _begin(false):
		return ERR_UNAVAILABLE
	_by_address = true
	_calling = at
	return OK


func _begin(server: bool, players := 0) -> bool:
	if steam == null:
		if not SteamApi.start():
			refusal = SteamApi.trouble
			return false
		steam = SteamApi.steam
	_server = server
	_seats = players
	steam.network_connection_status_changed.connect(_on_line)
	steam.lobby_created.connect(_on_made)
	steam.lobby_match_list.connect(_on_found)
	steam.lobby_joined.connect(_on_entered)
	_status = CONNECTION_CONNECTING
	_opened_at = Time.get_ticks_msec()
	_polled_at = _opened_at
	return true


func _cant(why: String) -> Error:
	refusal = why
	_shut_down()
	return ERR_CANT_CREATE


func _look() -> void:
	_asked_at = Time.get_ticks_msec()
	_asking = true
	steam.addRequestLobbyListStringFilter("game", GAME_ID, EXACTLY)
	steam.addRequestLobbyListStringFilter("code", room_code, EXACTLY)
	steam.addRequestLobbyListDistanceFilter(WORLDWIDE)
	steam.requestLobbyList()


static func new_code() -> String:
	var dice := RandomNumberGenerator.new()   # (never the game's own dice: the maps are seeded)
	dice.randomize()
	var code := ""
	for i in RP.CODE_LEN:
		code += RP.CODE_CHARS[dice.randi_range(0, RP.CODE_CHARS.length() - 1)]
	return code


# ---------- what Steam says (only written down here) ----------

func _on_line(line: int, about: Dictionary, _was: int) -> void:
	_events.append(["line", line, about])


func _on_made(result: int, lobby: int) -> void:
	_events.append(["made", result, lobby])


func _on_found(lobbies: Array) -> void:
	_events.append(["found", lobbies])


func _on_entered(lobby: int, _rights: int, _locked: bool, answer: int) -> void:
	_events.append(["entered", lobby, answer])


# ---------- every frame ----------

func keep_alive() -> void:
	if _status != CONNECTION_DISCONNECTED:
		_polled_at = Time.get_ticks_msec()
		steam.run_callbacks()


func quiet_ms() -> int:
	return Time.get_ticks_msec() - _heard_at if _status == CONNECTION_CONNECTED and not _server else 0


func _poll() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	var now := Time.get_ticks_msec()
	if now - _polled_at > maxi(_stood_ms, 3000):
		_stood_ms = now - _polled_at
		push_warning("[steam] this game stood still for %.1f s (Steam kept the line up)" % (_stood_ms / 1000.0))
	_polled_at = now
	if _over:
		_shut_down()
		return
	steam.run_callbacks()
	_hear()   # (before the endings: somebody's last words are still waiting on a line that has ended)
	var evs := _events
	_events = []
	for ev: Array in evs:
		if _status == CONNECTION_DISCONNECTED:
			return
		match ev[0]:
			"open":
				_opened(new_code())
			"made":
				_lobby_made(ev[1], ev[2])
			"found":
				_lobbies_found(ev[1])
			"entered":
				_lobby_entered(ev[1], ev[2])
			"line":
				if _server:
					_guest_line(ev[1], ev[2])
				elif ev[1] == _conn:
					_host_line(ev[2])
	if _status == CONNECTION_DISCONNECTED or _over:
		return
	if _server:
		_answer_the_door()
	elif _calling != null:
		_connect()
	_watch_the_clock()
	if _status == CONNECTION_DISCONNECTED or _over:
		return
	_ping_all()
	_send_later()


# The host's room is open.
func _opened(code: String) -> void:
	room_code = code
	_status = CONNECTION_CONNECTED
	print("[steam] room open%s" % (" (by address, no lobby)" if _by_address else ""))
	room_opened.emit(code)


func _lobby_made(result: int, lobby: int) -> void:
	if not _server or _lobby != 0:
		return
	if result != OK_RESULT:
		_fail("Steam didn't open a room (%d). Try again in a bit." % result)
		return
	_lobby = lobby
	var code := new_code()
	# (the build is for a list of open games. A search never asks for it: a player with another one gets in as far as the
	# host's game, which tells them which version it is.)
	for pair: Array in [["game", GAME_ID], ["build", _build], ["code", code]]:
		if not steam.setLobbyData(lobby, pair[0], pair[1]):
			_fail("Steam didn't take the room code. Try again in a bit.")
			return
	_opened(code)


func _lobbies_found(lobbies: Array) -> void:
	if _server or _lobby != 0 or not _asking:
		return
	# (only ones that say our code: this may be the answer to a search that was given up on)
	var ours := lobbies.filter(func(l): return steam.getLobbyData(l, "code") == room_code)
	if ours.is_empty() and not lobbies.is_empty():
		return
	_asking = false
	if not ours.is_empty():
		_lobby = ours[0]
		_asked_at = Time.get_ticks_msec()
		steam.joinLobby(_lobby)
	elif Time.get_ticks_msec() - _opened_at >= look_for_ms:
		_fail("No game with that room code. Check the code with the host.")


func _lobby_entered(lobby: int, answer: int) -> void:
	if _server or lobby != _lobby or _entered:
		return
	if answer != ENTERED:
		_lobby = 0
		_fail("That game is full." if answer == LOBBY_FULL else "That game has ended." if answer == LOBBY_GONE
				else "Steam didn't let you into that game (%d)." % answer)
		return
	_entered = true
	var owner: int = steam.getLobbyOwner(lobby)
	if owner == steam.getSteamID():
		_fail("That game is on your own Steam account, and Steam won't connect an account to itself.")
		return
	_calling = owner


# Joining: connects as soon as Steam has its certificates. That takes it a second or two after it starts, and before that the
# host's looks forged to it ("Bad cert") and it hangs up.
func _connect() -> void:
	if steam.initAuthentication() != READY and Time.get_ticks_msec() - _opened_at < PAPERS_MS:
		return
	_conn = steam.connectByIPAddress(_calling, {}) if _by_address else steam.connectP2P(_calling, 0, {})
	_calling = null
	if _conn == 0:
		_fail("Couldn't get through to the host's game over Steam. Try again in a bit.")


# Host: news of a line to somebody.
func _guest_line(line: int, about: Dictionary) -> void:
	if int(about.get("listen_socket", 0)) != _listen:
		return
	match int(about.connection_state):
		Line.CONNECTING:
			_knocking[line] = [int(about.get("identity", 0)), Time.get_ticks_msec()]
		Line.CONNECTED:
			if _ids.get(line, -1) != 0:
				return
			var id := generate_unique_id()
			while id <= 1 or _clients.has(id) or _left.has(id):
				id = generate_unique_id()
			_ids[line] = id
			_lines[id] = line
			_clients[id] = true
			_heard[id] = Time.get_ticks_msec()
			var p := PackedByteArray([HELLO, 0, 0, 0, 0])
			p.encode_u32(1, id)
			_send_raw(id, p, TRANSFER_MODE_RELIABLE)
			peer_connected.emit(id)
		Line.CLOSED_THERE, Line.BROKEN:
			_guest_gone(line, int(about.get("end_reason", 0)))


func _guest_gone(line: int, why: int) -> void:
	var id: int = _ids.get(line, 0)
	_hang_up(line, 0)
	if id != 0:
		if why == End.LEFT and not _left.has(id):
			_left[id] = "left"
		_lines.erase(id)
		_forget(id)


# Host: whoever is in our lobby comes in, while there's room.
func _answer_the_door() -> void:
	for line: int in _knocking.keys():
		var who: int = _knocking[line][0]
		if _by_address or _in_lobby(who):
			_knocking.erase(line)
			if _refusing or _ids.size() >= _seats:
				_hang_up(line, End.FULL)
			elif steam.acceptConnection(line) == OK_RESULT:
				_ids[line] = 0
			else:
				_hang_up(line, 0)
		elif Time.get_ticks_msec() - int(_knocking[line][1]) > knock_ms:
			_hang_up(line, End.STRANGER)


func _in_lobby(who: int) -> bool:
	for i in steam.getNumLobbyMembers(_lobby):
		if steam.getLobbyMemberByIndex(_lobby, i) == who:
			return true
	return false


# Joined: news of our line to the host.
func _host_line(about: Dictionary) -> void:
	var state := int(about.connection_state)
	if state == Line.CONNECTED:
		_lines[1] = _conn   # (we're in once the host's game says HELLO)
		_heard_at = Time.get_ticks_msec()
	elif state in [Line.CLOSED_THERE, Line.BROKEN]:
		_ended_by(int(about.get("end_reason", 0)), str(about.get("end_debug", "")))


func _watch_the_clock() -> void:
	var now := Time.get_ticks_msec()
	if _status == CONNECTION_CONNECTING:
		if _by_address or _entered:
			return   # (the line itself gives up: TIMEOUT_INITIAL)
		if not _server and _lobby == 0 and not _asking:
			if now - _asked_at >= LOOK_AGAIN_MS:
				_look()
		elif now - (_opened_at if _server else _asked_at) > answer_ms:
			_fail("Steam isn't answering. Is it online?")
	elif _server:
		for line: int in _ids.keys():
			var id: int = _ids[line]
			if id != 0 and now - int(_heard.get(id, now)) > give_up_ms:
				_guest_gone(line, 0)
	elif quiet_ms() > give_up_ms:
		_ended_by(0, "said nothing for too long")


# ---------- messages ----------

func _hear() -> void:
	for id: int in _lines.keys():
		var line: int = _lines[id]
		var got: Array = []
		while true:
			var some: Array = steam.receiveMessagesOnConnection(line, AT_ONCE)
			got.append_array(some)
			if some.size() < AT_ONCE:
				break
		# Positions sent while this game stood still are old news (relay_line.gd says why never at the host).
		var loose := 0
		if not _server and got.size() > RelayLine.MAX_LOOSE:
			for m: Dictionary in got:
				loose += 0 if int(m.flags) & RELIABLE else 1
			if loose <= RelayLine.MAX_LOOSE:
				loose = 0
		for m: Dictionary in got:
			if loose > 0 and not int(m.flags) & RELIABLE:
				loose -= 1
				if loose >= RelayLine.KEEP_LOOSE:
					continue
			if not _take(id, line, m):
				return


# (false: that was the end of it)
func _take(from: int, line: int, m: Dictionary) -> bool:
	var bytes: PackedByteArray = m.payload
	if bytes.is_empty():
		return true
	if not _server:
		_heard_at = Time.get_ticks_msec()
		if bytes[0] == HELLO and bytes.size() == 5 and _status == CONNECTION_CONNECTING:
			_my_id = bytes.decode_u32(1)
			_status = CONNECTION_CONNECTED
			peer_connected.emit(1)
			return _status == CONNECTION_CONNECTED
		if bytes[0] == BYE:
			_ended_by(End.KICKED, "")
			return false
	# Steam has no "newest only": one that was overtaken on the way is dropped here.
	if bytes[0] == GAME and bytes.size() > 1 and bytes[1] == TRANSFER_MODE_UNRELIABLE_ORDERED:
		if int(m.message_number) < int(_newest.get(line, 0)):
			return true
		_newest[line] = int(m.message_number)
	_receive(from, bytes)
	return _status != CONNECTION_DISCONNECTED


func _send_raw(to: int, p: PackedByteArray, how: int) -> void:
	var line: int = _lines.get(to, 0)
	if line == 0:
		return
	if how != TRANSFER_MODE_RELIABLE:
		_sent(steam.sendMessageToConnection(line, p, 0))
	elif _later.has(line):
		_later[line].append(p)   # (behind the ones already waiting: they must arrive in order)
	elif _sent(steam.sendMessageToConnection(line, p, RELIABLE)) == NO_ROOM_NOW:
		_later[line] = [p]


func _sent(answer: Dictionary) -> int:
	var r := int(answer.get("result", 0))
	if r != OK_RESULT and r != NO_CONNECTION:
		_failed_sends += 1
	return r


func _send_later() -> void:
	for line: int in _later.keys():
		var waiting: Array = _later[line]
		while not waiting.is_empty() and _sent(steam.sendMessageToConnection(line, waiting[0], RELIABLE)) != NO_ROOM_NOW:
			waiting.pop_front()
		if waiting.is_empty():
			_later.erase(line)


func _get_unique_id() -> int:
	return 1 if _server else _my_id


# ---------- endings ----------

# (Unlike the relay, Steam lets the host really hang up on somebody.)
func _disconnect_peer(peer: int, force: bool) -> void:
	var line: int = _lines.get(peer, 0)
	super(peer, force)
	if line != 0:
		_lines.erase(peer)
		_kicked.erase(peer)
		_heard.erase(peer)
		_hang_up(line, End.KICKED)


# (`linger`: what was said before this still gets there)
func _hang_up(line: int, why: int) -> void:
	steam.closeConnection(line, why, "", true)
	_knocking.erase(line)
	_ids.erase(line)
	_later.erase(line)
	_newest.erase(line)


# It never got going: `why` is for the menu.
func _fail(why: String) -> void:
	refusal = why
	push_warning("[steam] no game: %s" % why)
	_shut_down()


# Joined: our line to the host has ended. What came in before that is read first (why we were sent away, for one).
func _ended_by(why: int, steam_says: String) -> void:
	if _over:
		return
	var quiet := Time.get_ticks_msec() - _heard_at if _heard_at > 0 else 0
	match why:
		End.KICKED:
			refusal = "The host removed you from the game."
		End.FULL:
			refusal = "That game is full."
		End.STRANGER:
			refusal = "The host's game couldn't find you in its Steam room. Try again."
		_:
			if _status == CONNECTION_CONNECTING:
				refusal = "Couldn't get through to the host's game over Steam. Try again in a bit."
			elif _goodbye or why == End.LEFT:
				ended = "The host left the game."
			elif quiet >= QUIET_IS_LOST_MS:
				ended = "The connection was lost: nothing came through for %d seconds. (The internet at one end, or Steam.) You can join again with the same code." % roundi(quiet / 1000.0)
			else:
				ended = "The host's connection was lost, so the game ended."
	push_warning("[steam] closed (%d %s): joined, room %s, connected %d s, quiet for %d ms before, %d failed send(s), longest standstill %.1f s: %s" % [
			why, _no_ids(steam_says), room_code, (Time.get_ticks_msec() - _opened_at) / 1000, quiet, _failed_sends, _stood_ms / 1000.0,
			refusal if refusal != "" else ended])
	if _inbox.is_empty():
		_shut_down()
	else:
		_over = true


# Nobody's Steam id goes in a log.
static func _no_ids(text: String) -> String:
	return RegEx.create_from_string("\\d{9,}").sub(text, "#", true)


# Leaving on purpose: say so first, and wait until it has got there.
func _close() -> void:
	if _status == CONNECTION_CONNECTED:
		for id: int in _lines:
			_send_raw(id, PackedByteArray([LEFT]), TRANSFER_MODE_RELIABLE)
			steam.flushMessagesOnConnection(_lines[id])
		var end := Time.get_ticks_msec() + LAST_WORDS_MS
		while Time.get_ticks_msec() < end and _lines.values().any(_unheard):
			OS.delay_msec(2)
	_shut_down()


func _unheard(line: int) -> bool:
	var s: Dictionary = steam.getConnectionRealTimeStatus(line, 0, true).get("connection_status", {})
	return int(s.get("state", 0)) == Line.CONNECTED and int(s.get("pending_reliable", 0)) + int(s.get("sent_unacknowledged_reliable", 0)) > 0


func _shut_down() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	_status = CONNECTION_DISCONNECTED
	_let_go()
	_inbox.clear()
	for id in _clients:
		peer_disconnected.emit(id)
	_clients.clear()


# Everything of ours at Steam: the lines, the door and the lobby.
func _let_go() -> void:
	if steam == null:
		return
	for of: Array in [[steam.network_connection_status_changed, _on_line], [steam.lobby_created, _on_made],
			[steam.lobby_match_list, _on_found], [steam.lobby_joined, _on_entered]]:
		if (of[0] as Signal).is_connected(of[1]):
			(of[0] as Signal).disconnect(of[1])
	for line: int in _ids.keys() + _knocking.keys() + ([_conn] if _conn != 0 else []):
		steam.closeConnection(line, End.LEFT, "", true)
	if _listen != 0:
		steam.closeListenSocket(_listen)
	if _lobby != 0:
		steam.leaveLobby(_lobby)
	_lines.clear()
	_ids.clear()
	_knocking.clear()
	_later.clear()
	_conn = 0
	_listen = 0
	_lobby = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and steam != null and _status != CONNECTION_DISCONNECTED:
		# Never a lobby left open behind a peer that's gone. (Only our variables still work here, none of our functions.)
		if _conn != 0:
			steam.closeConnection(_conn, End.LEFT, "", true)
		if _listen != 0:
			steam.closeListenSocket(_listen)
		if _lobby != 0:
			steam.leaveLobby(_lobby)
