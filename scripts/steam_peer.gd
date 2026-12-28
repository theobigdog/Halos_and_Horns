# Online play over Steam's free relay: a player still hosts and is still the referee, and Steam carries the packets.
#
# A room is a Steam lobby that carries our game id, the build and the first two letters of its five-letter code. Joining =
# searching every lobby in the world for those two, and asking the owners of what is found one after the other: into the lobby,
# a line to its owner, and the whole code said to them. The host lets in nobody who isn't in the lobby or has the code wrong.
# ANYBODY can read what a lobby says: never the whole code, a role, a name, or anything about a round. And whoever is in a
# lobby sees the others' Steam accounts, so a player leaves it again as soon as they are in the game.
#
# The host knows each player's Steam account (Steam vouches for it): bans and kicks go by that, and one account has one seat.
#
# Steam won't connect an account to itself, so on one PC two games can only talk by plain address (host_at, join_at):
# the same lines without the lobby and without the relay. Only the tests use that.
#
# A game that stands still needs no help here (relay_line.gd's thread): Steam's own keeps the line up and what comes in
# waits. What is the same through Drew's relay is in room_peer.gd. Ours alone:
#   HELLO [HELLO, id u32]   host -> client: you're in, and this is your number
#   CODE  [CODE, 5 letters] client -> host: the first thing said, or there is no HELLO
extends "res://scripts/room_peer.gd"

const SteamApi = preload("res://scripts/steam_api.gd")
const RP = preload("res://relay/relay_protocol.gd")
const RelayLine = preload("res://scripts/relay_line.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")

const HELLO := 6
const CODE := 7
const TOLD := 2                   # so many letters of the code are in the lobby (961 pairs: rooms with the same two are few)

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
enum End { LEFT = 1001, KICKED = 1002, FULL = 1003, STRANGER = 1004, WRONG_CODE = 1005, TOO_MANY = 1006, BANNED = 1007, ELSEWHERE = 1008,
	WAIT = 1100 }                 # (WAIT and so many seconds, WAIT_MOST of them at most)
const WAIT_MOST := 600

const SPARE_SEATS := 8            # Steam doesn't find a full lobby at all, so ours never is: the host says "full" itself
const LOOK_FOR_MS := 10000        # a new lobby takes a second or two to be found
const LOOK_AGAIN_MS := 1000
const ANSWER_MS := 20000          # how long Steam may take over a lobby
const KNOCK_MS := 10000           # how long the host waits for Steam to say that somebody is in the lobby
const PAPERS_MS := 10000          # how long we wait for Steam to be ready before connecting all the same
const LAST_WORDS_MS := 1200
const NEXT_ROOM_MS := 10000       # joining: how long one room may take to answer while others wait to be asked
const ROOM_LOOK_MS := 5000        # how often the host looks whether the lobby is still its own
const MOST_AT_DOOR := 8           # host: lines taken that haven't said the code yet
const TRIES := 5.0                # host: wrong codes from one account...
const TRY_BACK_S := 600.0         # ...and how long till it has one more. (Both first guesses)
const QUIET_IS_LOST_MS := 4000
const AT_ONCE := 256
const UNREAD_MS := 3000

# (these are only ever set by tests)
var steam: Object = null          # a stand-in for the plugin
var give_up_ms := RelayLine.GIVE_UP_MS   # a game that says nothing for this long has hung
var look_for_ms := LOOK_FOR_MS
var knock_ms := KNOCK_MS
var answer_ms := ANSWER_MS
var next_room_ms := NEXT_ROOM_MS
var room_look_ms := ROOM_LOOK_MS

# Host, set by net_game.gd: may this Steam account come in? 0: yes. -1: never. Else: in so many seconds.
var may_come := Callable()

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
var _saying := {}                 # host: line -> since when we listen for the code
var _accounts := {}               # line -> the Steam id at the other end
var _tries := {}                  # host: Steam id -> [tries left, when that was (msec)]
var _looked_at := 0               # host: when we last looked at our lobby...
var _not_ours := 0                # ...and how often in a row it was no longer ours
var _making := false              # host: a lobby has been asked for
var _rooms: Array = []            # joining: lobbies still to be asked
var _asked := {}                  # joining: lobby -> how often it was
var _called_at := 0               # joining: when we rang at this one
var _why_not := ""                # joining: what the last one that had something to say said
var _later := {}                  # line -> messages that must arrive, for which Steam had no room yet
var _newest := {}                 # line -> the number of the newest message "in order"
var _heard_at := 0                # joined: when the host last said anything
var _polled_at := 0
var _stood_ms := 0
var _failed_sends := 0
var unread := 0                   # how often nothing was read for UNREAD_MS or more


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
	_make_lobby()
	return OK


func _make_lobby() -> void:
	_making = true
	_looked_at = Time.get_ticks_msec()
	_not_ours = 0
	steam.createLobby(LOBBY_UNLISTED, _seats + 1 + SPARE_SEATS)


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
	steam.addRequestLobbyListStringFilter("letters", room_code.left(TOLD), EXACTLY)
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
		_run_callbacks()


func quiet_ms() -> int:
	return Time.get_ticks_msec() - _heard_at if _status == CONNECTION_CONNECTED and not _server else 0


func _poll() -> void:
	if _status == CONNECTION_DISCONNECTED:
		return
	var now := Time.get_ticks_msec()
	var gap := now - _polled_at
	_stood_ms = maxi(_stood_ms, gap)
	if gap >= UNREAD_MS:
		# (Every time. With a "[still]" line beside it the whole game stood still, and that says why (standstill.gd). Without one the
		# pictures went on, and only nobody asked for messages.)
		unread += 1
		push_warning("[steam] no messages read for %.1f s (Steam kept the line up)" % (gap / 1000.0))
	_polled_at = now
	_next_picture()
	if _over:
		_shut_down()
		return
	_run_callbacks()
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


# How long this PC's Steam takes over it is counted apart, here and with each message (frame_probe.gd steam_us).
func _run_callbacks() -> void:
	var t := Time.get_ticks_usec()
	steam.run_callbacks()
	FrameProbe.steam_us += Time.get_ticks_usec() - t


func _get_messages(line: int, most: int) -> Array:
	var t := Time.get_ticks_usec()
	var got: Array = steam.receiveMessagesOnConnection(line, most)
	FrameProbe.steam_us += Time.get_ticks_usec() - t
	return got


func _send_message(line: int, p: PackedByteArray, how: int) -> int:
	var t := Time.get_ticks_usec()
	var answer: Dictionary = steam.sendMessageToConnection(line, p, how)
	FrameProbe.steam_us += Time.get_ticks_usec() - t
	return _sent(answer)


# The host's room is open.
func _opened(code: String) -> void:
	room_code = code
	_status = CONNECTION_CONNECTED
	print("[steam] room open%s" % (" (by address, no lobby)" if _by_address else ""))
	room_opened.emit(code)


func _lobby_made(result: int, lobby: int) -> void:
	if not _server or not _making:
		if result == OK_RESULT and lobby != _lobby:
			steam.leaveLobby(lobby)   # (one too many)
		return
	_making = false
	var again := room_code != ""   # (the room is open and goes on: only its lobby is new, _look_after_lobby)
	if result != OK_RESULT:
		if not again:
			_fail("Steam didn't open a room (%d). Try again in a bit." % result)
		return
	_lobby = lobby
	var code := room_code if again else new_code()
	# (the build is for a list of open games. A search never asks for it: a player with another one gets in as far as the
	# host's game, which tells them which version it is.)
	for pair: Array in [["game", GAME_ID], ["build", _build], ["letters", code.left(TOLD)]]:
		if not steam.setLobbyData(lobby, pair[0], pair[1]):
			if again:
				_lose_lobby()
			else:
				_fail("Steam didn't take the room code. Try again in a bit.")
			return
	if not again:
		_opened(code)


# Host: when this PC's Steam drops out for a moment it leaves the lobby, and nobody finds the room any more. The players in the
# game don't need it, whoever wants to join does: a new one, for the same code.
func _look_after_lobby() -> void:
	var now := Time.get_ticks_msec()
	if _by_address or now - _looked_at < room_look_ms:
		return
	if _making and now - _looked_at < answer_ms:
		return
	_looked_at = now
	if _lobby != 0:
		_not_ours = 0 if steam.getLobbyOwner(_lobby) == steam.getSteamID() else _not_ours + 1
		if _not_ours < 2:
			return
		push_warning("[steam] the room's lobby was lost: opening another")
		_lose_lobby()
	_make_lobby()


func _lose_lobby() -> void:
	if _lobby != 0:
		steam.leaveLobby(_lobby)
	_lobby = 0
	_not_ours = 0


# Joining: what a search found. Each of them may be the one, or somebody else's with the same first letters.
func _lobbies_found(lobbies: Array) -> void:
	if _server or _lobby != 0 or not _asking:
		return
	# (only ones that say our letters: this may be the answer to a search that was given up on)
	var ours := lobbies.filter(func(l): return steam.getLobbyData(l, "letters") == room_code.left(TOLD))
	if ours.is_empty() and not lobbies.is_empty():
		return
	_asking = false
	for l: int in ours:
		if not _asked.has(l):
			_asked[l] = 0
			_rooms.append(l)
	_next_room()


# Joining: on to the next that may be ours. With none left: look again (_watch_the_clock), till it's time to give up.
func _next_room() -> void:
	_leave_room()
	if not _rooms.is_empty():
		_lobby = _rooms.pop_front()
		_asked[_lobby] += 1
		_asked_at = Time.get_ticks_msec()
		steam.joinLobby(_lobby)
	elif _why_not != "":
		_fail(_why_not)
	elif Time.get_ticks_msec() - _opened_at >= look_for_ms:
		_fail("No game with that room code. Check the code with the host.")


func _leave_room() -> void:
	if _conn != 0:
		steam.closeConnection(_conn, End.LEFT, "", false)
		_accounts.erase(_conn)
	if _lobby != 0:
		steam.leaveLobby(_lobby)
	_lines.erase(1)
	_conn = 0
	_calling = null
	_lobby = 0
	_entered = false


func _lobby_entered(lobby: int, answer: int) -> void:
	if _server or lobby != _lobby or _entered:
		return
	if answer != ENTERED:
		if answer != LOBBY_GONE:
			_why_not = "That game is full." if answer == LOBBY_FULL else "Steam didn't let you into that game (%d)." % answer
		_lobby = 0
		_next_room()
		return
	_entered = true
	var owner: int = steam.getLobbyOwner(lobby)
	if owner == steam.getSteamID():
		_why_not = "That game is on your own Steam account, and Steam won't connect an account to itself."
		_next_room()
		return
	_calling = owner


# Joining: connects as soon as Steam has its certificates. That takes it a second or two after it starts, and before that the
# host's looks forged to it ("Bad cert") and it hangs up.
func _connect() -> void:
	if steam.initAuthentication() != READY and Time.get_ticks_msec() - _opened_at < PAPERS_MS:
		return
	_conn = steam.connectByIPAddress(_calling, {}) if _by_address else steam.connectP2P(_calling, 0, {})
	if _conn != 0 and not _by_address:
		_accounts[_conn] = _calling
	_calling = null
	_called_at = Time.get_ticks_msec()
	if _conn == 0:
		if _by_address:
			_fail(NO_ANSWER)
		else:
			_why_not = NO_ANSWER
			_next_room()


const NO_ANSWER := "Couldn't get through to the host's game over Steam. Try again in a bit."


# Host: news of a line to somebody.
func _guest_line(line: int, about: Dictionary) -> void:
	if int(about.get("listen_socket", 0)) != _listen:
		return
	match int(about.connection_state):
		Line.CONNECTING:
			_knocking[line] = [int(about.get("identity", 0)), Time.get_ticks_msec()]
		Line.CONNECTED:
			if _ids.get(line, -1) != 0 or _saying.has(line):
				return
			if _by_address:
				_let_in(line)
			else:
				_saying[line] = Time.get_ticks_msec()
		Line.CLOSED_THERE, Line.BROKEN:
			_guest_gone(line, int(about.get("end_reason", 0)))


# Host: they are in the game from here on.
func _let_in(line: int) -> void:
	_saying.erase(line)
	# One seat for each account. The older line goes: a game that crashed still has one, and it is them who are at the door.
	var who: int = _accounts.get(line, 0)
	for old: int in _ids.keys():
		if old != line and who != 0 and _accounts.get(old, 0) == who:
			_guest_gone(old, 0, End.ELSEWHERE)
	if _refusing or _with_line().size() >= _seats:
		_hang_up(line, End.FULL)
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


func account_of(id: int) -> int:
	return int(_accounts.get(_lines.get(id, 0), 0))


func name_of(id: int) -> String:
	var who := account_of(id)
	if who == 0 or steam.requestUserInformation(who, true):   # (yes: Steam is still fetching it)
		return ""
	var n := str(steam.getFriendPersonaName(who))
	return "" if n == "[unknown]" else n


# (`tell`: what the other end hears, if it is still there)
func _guest_gone(line: int, why: int, tell := 0) -> void:
	var id: int = _ids.get(line, 0)
	_hang_up(line, tell)
	if id != 0:
		if why == End.LEFT and not _left.has(id):
			_left[id] = "left"
		_lines.erase(id)
		_forget(id)


# Host: whoever is in our lobby is listened to, and with the right code they come in.
func _answer_the_door() -> void:
	for line: int in _knocking.keys():
		var who: int = _knocking[line][0]
		if _by_address:
			_knocking.erase(line)
			if _refusing or _ids.size() >= _seats:
				_hang_up(line, End.FULL)
			else:
				_take_line(line)
			continue
		if _knocking[line].size() == 2:   # (asked once for each knock)
			var no := _turned_away(who)
			if no != 0:
				_hang_up(line, no)
				continue
			_knocking[line].append(true)
		if _in_lobby(who):
			for other: int in _ids.keys():   # (one at a time from each account)
				if _ids[other] == 0 and _accounts.get(other, 0) == who:
					_hang_up(other, End.ELSEWHERE)
			if _ids.values().count(0) < MOST_AT_DOOR:
				_knocking.erase(line)
				_accounts[line] = who
				_take_line(line)
				continue
		if _knocking.has(line) and Time.get_ticks_msec() - int(_knocking[line][1]) > knock_ms:
			_hang_up(line, End.STRANGER)
	for line: int in _saying.keys():
		_hear_code(line)


func _take_line(line: int) -> void:
	if steam.acceptConnection(line) == OK_RESULT:
		_ids[line] = 0
	else:
		_hang_up(line, 0)


# Host: why somebody isn't even let as far as the code (0: they are).
func _turned_away(who: int) -> int:
	var wait := int(may_come.call(who)) if may_come.is_valid() else 0
	if wait != 0:
		return End.BANNED if wait < 0 else End.WAIT + mini(wait, WAIT_MOST)
	return End.TOO_MANY if _tries_left(who) < 1.0 else 0


func _tries_left(who: int) -> float:
	var had: Array = _tries.get(who, [TRIES, 0])
	return minf(float(had[0]) + (Time.get_ticks_msec() - int(had[1])) / 1000.0 / TRY_BACK_S, TRIES)


# Host: the first thing somebody says is the room's code. Nothing else of theirs is looked at before that.
func _hear_code(line: int) -> void:
	var got := _get_messages(line, 1)
	if got.is_empty():
		if Time.get_ticks_msec() - int(_saying[line]) > knock_ms:
			_hang_up(line, End.WRONG_CODE)
	elif got[0].payload == _my_code():
		_let_in(line)
	else:
		var who: int = _accounts.get(line, 0)
		_tries[who] = [_tries_left(who) - 1.0, Time.get_ticks_msec()]
		_hang_up(line, End.WRONG_CODE)


func _my_code() -> PackedByteArray:
	return PackedByteArray([CODE]) + room_code.to_ascii_buffer()


func _in_lobby(who: int) -> bool:
	for i in steam.getNumLobbyMembers(_lobby):
		if steam.getLobbyMemberByIndex(_lobby, i) == who:
			return true
	return false


# Joined: news of our line to the host.
func _host_line(about: Dictionary) -> void:
	var state := int(about.connection_state)
	if state == Line.CONNECTED:
		if _lines.has(1):
			return
		_lines[1] = _conn   # (we're in once the host's game says HELLO)
		_heard_at = Time.get_ticks_msec()
		if not _by_address:
			_send_raw(1, _my_code(), TRANSFER_MODE_RELIABLE)
	elif state in [Line.CLOSED_THERE, Line.BROKEN]:
		_ended_by(int(about.get("end_reason", 0)), str(about.get("end_debug", "")))


func _watch_the_clock() -> void:
	var now := Time.get_ticks_msec()
	if _status == CONNECTION_CONNECTING:
		if _by_address or _entered:
			# (the line itself gives up: TIMEOUT_INITIAL. With others still to be asked this one waits its second turn)
			if _conn != 0 and now - _called_at > next_room_ms and not _rooms.is_empty():
				if _asked[_lobby] < 2:
					_rooms.append(_lobby)
				_why_not = NO_ANSWER
				_next_room()
			return
		if not _server and _lobby == 0 and not _asking:
			if now - _asked_at >= LOOK_AGAIN_MS:
				_look()
		elif now - (_opened_at if _server else _asked_at) > answer_ms:
			_fail("Steam isn't answering. Is it online?")
	elif _server:
		_look_after_lobby()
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
			var some := _get_messages(line, AT_ONCE)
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
		_receive(from, bytes)   # (at the host it counts)
		return true
	if not _server:
		_heard_at = Time.get_ticks_msec()
		if bytes[0] == HELLO and bytes.size() == 5 and _status == CONNECTION_CONNECTING:
			_my_id = bytes.decode_u32(1)
			_status = CONNECTION_CONNECTED
			if _lobby != 0:
				steam.leaveLobby(_lobby)   # (its work is done, and it shows the players' Steam accounts to each other)
				_lobby = 0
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
		_send_message(line, p, 0)
	elif _later.has(line):
		_later[line].append(p)   # (behind the ones already waiting: they must arrive in order)
	elif _send_message(line, p, RELIABLE) == NO_ROOM_NOW:
		_later[line] = [p]


func _sent(answer: Dictionary) -> int:
	var r := int(answer.get("result", 0))
	if r != OK_RESULT and r != NO_CONNECTION:
		_failed_sends += 1
	return r


func _send_later() -> void:
	for line: int in _later.keys():
		var waiting: Array = _later[line]
		while not waiting.is_empty() and _send_message(line, waiting[0], RELIABLE) != NO_ROOM_NOW:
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
	_saying.erase(line)
	_accounts.erase(line)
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
	if _status == CONNECTION_CONNECTING and not _by_address and why != End.FULL:
		if why != End.WRONG_CODE:   # (somebody else's room with the same first letters)
			_why_not = _said_no(why)
		_next_room()
		return
	var quiet := Time.get_ticks_msec() - _heard_at if _heard_at > 0 else 0
	match why:
		End.KICKED:
			refusal = "The host removed you from the game."
		End.FULL:
			refusal = "That game is full."
		End.ELSEWHERE:
			ended = "Your Steam account joined this game again, so this one was closed."
		_:
			if _status == CONNECTION_CONNECTING:
				refusal = NO_ANSWER
			elif _goodbye or why == End.LEFT:
				ended = "The host left the game."
			elif quiet >= QUIET_IS_LOST_MS:
				ended = "The connection was lost: nothing came through for %d seconds. (The internet at one end, or Steam.) You can join again with the same code." % roundi(quiet / 1000.0)
			else:
				ended = "The host's connection was lost, so the game ended."
	push_warning("[steam] closed (%d %s): joined, room %s, connected %d s, quiet for %d ms before, %d failed send(s), longest standstill %.1f s: %s" % [
			why, _no_ids(steam_says), room_code, (Time.get_ticks_msec() - _opened_at) / 1000, quiet, _failed_sends, _stood_ms / 1000.0,
			refusal if refusal != "" else ended])
	_end_once_read()


# Joining: what a host that doesn't take our line means by it.
static func _said_no(why: int) -> String:
	if why > End.WAIT and why <= End.WAIT + WAIT_MOST:
		var s := why - End.WAIT
		return "You were kicked. You can come back in %d second%s." % [s, "" if s == 1 else "s"]
	match why:
		End.BANNED:
			return "The host doesn't want you in this game."
		End.TOO_MANY:
			return "Too many wrong room codes. Try again in a while."
		End.STRANGER:
			return "The host's game couldn't find you in its Steam room. Try again."
	return NO_ANSWER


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
	_empty()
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
	_saying.clear()
	_accounts.clear()
	_rooms.clear()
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
