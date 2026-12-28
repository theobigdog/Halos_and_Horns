# How much each player may send the host of a room (room_peer.gd), and how long the host may take over reading it.
#
# Godot reads a packet before any function of ours sees it. net_game.gd's _asks() counts what is asked of the host; this counts
# everything that comes in. All of it is far above what a game sends, and so much is allowed "at once" because a line, or a host,
# that stood still for its longest (relay_line.gd GIVE_UP_MS) hands over all of that time in one go.
# Over a limit the player goes, and nothing more of theirs is read (room_peer.gd too_much). A single packet is never dropped:
# Godot's multiplayer can't carry on once one that had to arrive is missing.
# (Every number is a first guess. The log says with each round how near anybody came: most_said.)
extends RefCounted

const KB := 1024.0

# [a second, at once]
const MESSAGES := [400.0, 15000.0]
const BYTES := [100.0 * KB, 2048.0 * KB]
const BIGGEST := 8 * 1024
# Somebody who may build sends whole pieces of a map (net_game.gd ops_texts). For a while after too: an edit may still be on its way.
const BUILD_BYTES := [2048.0 * KB, 20480.0 * KB]
const BUILD_BIGGEST := 250 * 1024 + 2   # (room_peer.gd's MAX_PACKET, and its own two bytes)
const BUILD_AFTER_MS := 180000
# Before they're let in (net_game.gd _come_in) a game says hello, and then only that it's still there.
const NEW_MESSAGES := [20.0, 400.0]
const NEW_BYTES := 24 * 1024            # in all

# Reading, in ms.
const READING := [100.0, 2000.0]
const NEW_READING := [30.0, 40.0]       # for all who aren't in yet together: over it they wait, and nobody goes for it
const NOTED := [30.0, 250.0]            # what READING may become: the log says who got there
const USEC_FREE := 30.0                 # of each message: an ordinary one takes about 5 (Dec 27), and thousands may come at once
const USEC_A_BYTE := 6.0                # counted at most: a hiccup of the host's PC is nobody's fault
const A_PICTURE := 25.0                 # after so much in one picture...
const COSTLY := 1.0                     # ...whoever took that much lately waits for the next


class Use:
	var let_in := false
	var build_till := -1
	var messages := [0.0, 0]            # [what is in it, when that was so (msec)]: it runs out at so much a second
	var bytes := [0.0, 0]
	var reading := [0.0, 0]
	var noted := [0.0, 0]
	var noted_said := false
	var in_all := 0
	var waits := false                  # for the next picture
	var second := [0, 0, 0, 0.0]        # [since (msec), messages, bytes, ms of reading]


var picture := 0.0                      # ms of reading in this picture
var most := {"message": 0, "messages": 0, "bytes": 0, "ms": 0.0}   # from anybody: the biggest one, and in one second

var _use := {}                          # player -> Use
var _new := [0.0, 0]


func of(id: int) -> Use:
	if not _use.has(id):
		_use[id] = Use.new()
	return _use[id]


func forget(id: int) -> void:
	_use.erase(id)


func let_in(id: int) -> void:
	of(id).let_in = true


func may_build(id: int, t: int) -> void:
	of(id).build_till = t + BUILD_AFTER_MS


static func _level(b: Array, rate: float, t: int) -> float:
	b[0] = maxf(b[0] - (t - b[1]) * rate / 1000.0, 0.0)
	b[1] = t
	return b[0]


static func _add(b: Array, n: float, limit: Array, t: int) -> bool:   # (false: that is over it)
	b[0] = _level(b, limit[0], t) + n
	return b[0] <= limit[1]


# Something came in. -> "" or what was too much.
func came(id: int, size: int, t: int) -> String:
	var u := of(id)
	_this_second(u, t, 1, size, 0.0)
	most.message = maxi(most.message, size)
	var builds := t < u.build_till
	if size > (BUILD_BIGGEST if builds else BIGGEST):
		return "a message of %d KB" % roundi(size / KB)
	if not _add(u.messages, 1.0, MESSAGES if u.let_in else NEW_MESSAGES, t):
		return "too many messages"
	if not _add(u.bytes, size, BUILD_BYTES if builds else BYTES, t):
		return "too much at once"
	if not u.let_in:
		u.in_all += size
		if u.in_all > NEW_BYTES:
			return "too much before joining"
	return ""


# Godot took `usec` over reading one. -> "" or what was too much.
func was_read(id: int, size: int, usec: int, t: int) -> String:
	var u := of(id)
	var ms := clampf(usec - USEC_FREE, 0.0, size * USEC_A_BYTE) / 1000.0
	picture += ms
	_this_second(u, t, 0, 0, ms)
	if not u.let_in:
		_add(_new, ms, NEW_READING, t)
	if not _add(u.noted, ms, NOTED, t) and not u.noted_said:
		u.noted_said = true
		print("[host] a player's messages take long to read (nothing is done about it yet)")
	return "" if _add(u.reading, ms, READING, t) else "messages that take too long to read"


func next_picture() -> void:
	picture = 0.0
	for u: Use in _use.values():
		u.waits = false


# Does what they sent wait for the next picture? (Once it does all the rest waits too, or it would be read out of order.)
func waits(id: int, t: int) -> bool:
	var u := of(id)
	if not u.waits:
		if u.let_in:
			u.waits = picture >= A_PICTURE and _level(u.reading, READING[0], t) >= COSTLY
		else:
			u.waits = picture >= A_PICTURE or _level(_new, NEW_READING[0], t) >= NEW_READING[1]
	return u.waits


func _this_second(u: Use, t: int, messages: int, size: int, ms: float) -> void:
	var s: Array = u.second
	if t - s[0] >= 1000:
		s[0] = t
		s[1] = 0
		s[2] = 0
		s[3] = 0.0
	s[1] += messages
	s[2] += size
	s[3] += ms
	most.messages = maxi(most.messages, s[1])
	most.bytes = maxi(most.bytes, s[2])
	most.ms = maxf(most.ms, s[3])


# For the host's log. ("In one second" is more than a game sends in one, after a standstill.)
func most_said() -> String:
	return "the biggest message %.1f KB; in one second %d messages, %.1f KB, %.1f ms to read" % [most.message / KB, most.messages, most.bytes / KB, most.ms]
