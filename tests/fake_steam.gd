# A stand-in for Steam, for tests/test_steam_peer.gd: lobbies and lines between several "accounts" inside one process, with
# only the functions steam_peer.gd uses. One World, and one of these for each account.
extends RefCounted

signal network_connection_status_changed(line: int, about: Dictionary, was: int)
signal lobby_created(result: int, lobby: int)
signal lobby_match_list(lobbies: Array)
signal lobby_joined(lobby: int, rights: int, locked: bool, answer: int)


class World:
	var next := 100
	var lobbies := {}          # id -> {type, limit, members, data, from (msec: found by a search from then on)}
	var doors := {}            # account -> listen socket
	var lines := {}            # line -> {other, me (a FakeSteam), who, socket, state, box, number}
	var accounts := {}         # account -> FakeSteam
	var found_after_ms := 0    # how long a new lobby stays unfound
	var members_late_ms := 0   # how long the others don't see that somebody came in
	var deaf := {}             # accounts whose game stands still: a line to them is never answered
	var taken := []            # every line anybody took: [host's account, the other's]
	var names := {}            # account -> what Steam calls them
	var names_late_ms := 0     # how long Steam takes to fetch somebody's name

	func new_id() -> int:
		next += 1
		return next


var world: World
var me := 0
var silent := false            # Steam never answers
var ready_at := 0              # when Steam has its certificates (msec)
var full_queue := 0            # the next so many reliable messages find no room
var asked: Array = []          # every search: its filters
var _filters := {}
var _news: Array = []          # signals for the next run_callbacks
var _fetched := {}             # account -> when we have their name (msec)


func _init(w: World, account: int) -> void:
	world = w
	me = account
	w.accounts[account] = self


func run_callbacks() -> void:
	var news := _news
	_news = []
	for n: Callable in news:
		n.call()


func getSteamID() -> int:
	return me


func getPersonaName() -> String:
	return world.names.get(me, "Somebody")


func requestUserInformation(who: int, _only_name: bool) -> bool:
	return Time.get_ticks_msec() < int(_fetched.get_or_add(who, Time.get_ticks_msec() + world.names_late_ms))


func getFriendPersonaName(who: int) -> String:
	return world.names.get(who, "[unknown]")


func initAuthentication() -> int:
	return 100 if Time.get_ticks_msec() >= ready_at else 3


# ---------- lobbies ----------

func createLobby(type: int, limit: int) -> void:
	if silent:
		return
	var id := world.new_id()
	world.lobbies[id] = {"type": type, "limit": limit, "members": {me: 0}, "data": {}, "from": Time.get_ticks_msec() + world.found_after_ms}
	_news.append(func(): lobby_joined.emit(id, 0, false, 1))   # (the real one says this to the maker too)
	_news.append(func(): lobby_created.emit(1, id))


func setLobbyData(lobby: int, key: String, value: String) -> bool:
	world.lobbies[lobby].data[key] = value
	return true


func getLobbyData(lobby: int, key: String) -> String:
	return world.lobbies[lobby].data.get(key, "") if world.lobbies.has(lobby) else ""


func addRequestLobbyListStringFilter(key: String, value: String, how: int) -> void:
	_filters[key] = [value, how]


func addRequestLobbyListDistanceFilter(how_far: int) -> void:
	_filters["(distance)"] = how_far


func requestLobbyList() -> void:
	asked.append(_filters)
	if not silent:
		var hits := []
		for id: int in world.lobbies:
			var l: Dictionary = world.lobbies[id]
			var fits: bool = l.members.size() < l.limit and Time.get_ticks_msec() >= l.from
			for key: String in _filters:
				if key != "(distance)" and str(l.data.get(key, "")) != _filters[key][0]:
					fits = false
			if fits:
				hits.append(id)
		_news.append(func(): lobby_match_list.emit(hits))
	_filters = {}


func joinLobby(lobby: int) -> void:
	var l: Dictionary = world.lobbies.get(lobby, {})
	var answer := 2 if l.is_empty() else 4 if l.members.size() >= l.limit else 1
	if answer == 1:
		l.members[me] = Time.get_ticks_msec() + world.members_late_ms
	_news.append(func(): lobby_joined.emit(lobby, 0, false, answer))


# Steam drops out for a moment: this account is out of all its lobbies, and somebody else's now owns them.
func drops_out() -> void:
	for id: int in world.lobbies.keys():
		leaveLobby(id)


func leaveLobby(lobby: int) -> void:
	if world.lobbies.has(lobby):
		world.lobbies[lobby].members.erase(me)
		if world.lobbies[lobby].members.is_empty():
			world.lobbies.erase(lobby)


func getLobbyOwner(lobby: int) -> int:
	return world.lobbies[lobby].members.keys()[0] if world.lobbies.has(lobby) else 0


func _members(lobby: int) -> Array:
	var all: Dictionary = world.lobbies[lobby].members if world.lobbies.has(lobby) else {}
	return all.keys().filter(func(who): return who == me or Time.get_ticks_msec() >= all[who])


func getNumLobbyMembers(lobby: int) -> int:
	return _members(lobby).size()


func getLobbyMemberByIndex(lobby: int, i: int) -> int:
	return _members(lobby)[i]


# ---------- lines ----------

func createListenSocketP2P(_port: int, _options: Dictionary) -> int:
	world.doors[me] = world.new_id()
	return world.doors[me]


func closeListenSocket(_socket: int) -> bool:
	return world.doors.erase(me)


func connectP2P(who: int, _port: int, _options: Dictionary) -> int:
	if who == me or not world.doors.has(who) or Time.get_ticks_msec() < ready_at:
		return 0
	var here := world.new_id()
	if world.deaf.has(who):
		world.lines[here] = {"other": 0, "me": self, "who": who, "socket": 0, "state": 1, "box": [], "number": 0}
		return here
	var there := world.new_id()
	world.lines[here] = {"other": there, "me": self, "who": who, "socket": 0, "state": 1, "box": [], "number": 0}
	world.lines[there] = {"other": here, "me": world.accounts[who], "who": me, "socket": world.doors[who], "state": 1, "box": [], "number": 0}
	_tell(there, 1)
	return here


func _tell(line: int, state: int, why := 0) -> void:
	var l: Dictionary = world.lines[line]
	l.state = state
	var about := {"identity": l.who, "listen_socket": l.socket, "connection_state": state, "end_reason": why, "end_debug": "account 76000000000000000"}
	(l.me as RefCounted)._news.append(func(): l.me.network_connection_status_changed.emit(line, about, 0))


func acceptConnection(line: int) -> int:
	if not world.lines.has(line):
		return 8
	world.taken.append([me, world.lines[line].who])
	_tell(line, 3)
	_tell(world.lines[line].other, 3)
	return 1


func closeConnection(line: int, why: int, _words: String, _linger: bool) -> bool:
	if not world.lines.has(line):
		return false
	var other: int = world.lines[line].other
	world.lines.erase(line)
	if world.lines.has(other):
		_tell(other, 4, why)
	return true


func sendMessageToConnection(line: int, bytes: PackedByteArray, flags: int) -> Dictionary:
	if not world.lines.has(line) or world.lines[line].state != 3:
		return {"result": 3}
	if flags == 8 and full_queue > 0:
		full_queue -= 1
		return {"result": 25}
	var l: Dictionary = world.lines[line]
	l.number += 1
	if world.lines.has(l.other):
		world.lines[l.other].box.append({"payload": bytes.duplicate(), "flags": flags, "message_number": l.number})
	return {"result": 1}


func receiveMessagesOnConnection(line: int, most: int) -> Array:
	if not world.lines.has(line):
		return []
	var box: Array = world.lines[line].box
	var got := box.slice(0, most)
	world.lines[line].box = box.slice(most)
	return got


func flushMessagesOnConnection(_line: int) -> int:
	return 1


func getConnectionRealTimeStatus(_line: int, _lanes: int, _status: bool) -> Dictionary:
	return {}
