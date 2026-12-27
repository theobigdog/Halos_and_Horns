# A vote to kick somebody, for when the host is away (Dec 27). The host's game decides all of it (net_game.gd passes the words on);
# kick_vote_bar.gd shows it, the Players window starts it.
#   - Away: the host has touched neither mouse, keyboard nor pad for AWAY_AFTER s. One touch, and the vote is off.
#   - Never against the host. With FEWEST players or more, not while building together, on your own or in a test round.
#   - More than half of the others have to say yes within LASTS s (two at least; whoever asks has said yes). The others: all but the
#     host, the one it is about, and whoever came in during this round or less than HERE_FOR s ago. Those can't ask for one either.
#   - One vote at a time. After one, whoever asked and whoever it was about have AGAIN_AFTER s without another.
#   - Voted out: out for net_game.KICK_OUT s. The second time: out of this room till it closes. It is never in the host's list of
#     bans, and doesn't count toward the host's own second kick: the host wasn't there.
# The others are told names and numbers, nothing about who is on which team or still hiding, and not who asked or who said what.
# (All the numbers are first guesses.)
extends Node

const AWAY_AFTER := 180.0
const FEWEST := 4
const LASTS := 30.0
const AGAIN_AFTER := 300.0
const HERE_FOR := 120.0
const STICK := 0.4              # a pad's stick that drifts by itself is no hand

var net
var can := false                # everyone: may there be votes now?
var shown := {}                 # everyone: the vote as the bar shows it ({}: none)
var away_after := AWAY_AFTER    # (tests)
var here_for := HERE_FOR
var round_began := -INF         # host
var _touched := 0.0             # host: when a hand was last on the controls
var _open := {}                 # host: "n", "who", "by", "ends", "voters", "yes", "no"
var _n := 0
var _once := {}                 # host: key -> voted out once in this room
var _gone := []                 # host: who was voted out while the host was away


func _ready() -> void:
	touched()


func _input(event: InputEvent) -> void:
	if net.is_host and by_hand(event):
		touched()


static func by_hand(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return event.relative != Vector2.ZERO
	if event is InputEventJoypadMotion:
		return absf(event.axis_value) > STICK
	return event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton


func touched() -> void:
	_touched = net.now()


func away() -> bool:
	return net.now() - _touched >= away_after


# ---------- on the host ----------

func _possible() -> bool:
	return away() and net.peers.size() >= FEWEST and net.phase != "building" and not net.test_round and not net.solo_round


func may_vote(id: int) -> bool:
	if id == 1 or not net.peers.has(id) or net.peers[id].has("kicked") or net._silent(id):
		return false
	var came: float = net.peers[id]["came_at"]
	return net.now() - came >= here_for and not (net.phase in ["hiding", "hunting", "ended"] and came > round_began)


func needed(voters: int) -> int:
	return maxi(2, voters / 2 + 1)


# Somebody wants a vote about the player of this name (as the Players window has it). -> what to tell them.
func ask(by: int, who_name: String) -> String:
	var who := 0
	for id in net.peers:
		if net.peers[id]["name"] == who_name and not net.peers[id].has("kicked"):
			who = id
	var t: float = net.now()
	if who == 1:
		return "Nobody can vote to kick the host."
	if who == 0:
		return "They aren't here any more."
	if who == by:
		return "To go yourself: Esc, Leave."
	if not _possible():
		return "You can only vote to kick somebody while the host is away, with %d players or more." % FEWEST
	if not _open.is_empty():
		return "There is a vote already."
	if not may_vote(by):
		return "You can vote once you have been here a little longer, from the next round on."
	var wait := ceili((float(net.peers[by].get("next_vote", 0.0)) - t) / 60.0)
	if wait > 0:
		return "You can ask for another vote in %d minute%s." % [wait, "" if wait == 1 else "s"]
	if t < float(net.peers[who].get("left_alone", 0.0)):
		return "There was a vote about %s a moment ago." % who_name
	var voters: Array = net.peers.keys().filter(func(id: int) -> bool: return id != who and may_vote(id))
	if voters.size() < needed(voters.size()):
		return "Too few of the players here can vote yet."
	_n += 1
	_open = {"n": _n, "who": who, "by": by, "ends": t + LASTS, "voters": voters, "yes": [by], "no": []}
	print("[host] a vote to kick %s" % who_name)
	_tell_all()
	return "The vote is on: %d of %d have to say yes." % [needed(voters.size()), voters.size()]


func cast(id: int, n: int, yes: bool) -> void:
	if _open.is_empty() or n != _open["n"] or not id in _open["voters"] or id in _open["yes"] or id in _open["no"]:
		return
	_open["yes" if yes else "no"].append(id)
	_tell_all()


func tick() -> void:
	var was := can
	can = _possible()
	if not _gone.is_empty() and not away():
		net.main.host_note("While you were away the others voted out: %s." % ", ".join(_gone))
		_gone.clear()
	if _open.is_empty():
		if can != was:
			_tell_all()
		return
	var who: int = _open["who"]
	if not net.peers.has(who) or net.peers[who].has("kicked"):
		_over("")
		return
	if not can:
		_over("The host is back: the vote is off." if not away() else "The vote is off.")
		return
	var here := func(id: int) -> bool: return net.peers.has(id) and not net.peers[id].has("kicked")
	var voters: Array = _open["voters"].filter(here)
	var need := needed(voters.size())
	var yes: int = _open["yes"].filter(here).size()
	var no: int = _open["no"].filter(here).size()
	if yes >= need:
		_out(who)
	elif net.now() >= _open["ends"] or voters.size() - no < need:
		net.peers[who]["left_alone"] = net.now() + AGAIN_AFTER
		_over("The vote is over: %s stays." % net.peers[who]["name"], true)


func _over(said: String, counts := false) -> void:
	var by: int = _open["by"]
	if counts and net.peers.has(by):
		net.peers[by]["next_vote"] = net.now() + AGAIN_AFTER
	_open = {}
	_tell_all()
	if said != "":
		net.main.announce(said)
		for id in net._client_ids():
			net.s_announce.rpc_id(id, said)


func _out(who: int) -> void:
	var keys: Array = net._own_keys(who)
	var again := keys.any(func(k): return _once.has(k))
	for k in keys:
		_once[k] = true
		if again:
			net._out_of_room[k] = true
	if not again:
		net._keep_out(keys)
	if not net.peers[who]["name"] in _gone:
		_gone.append(net.peers[who]["name"])
	_over("", true)
	net.kick(who, "The others voted you out a second time, so you can't come back to this room." if again
			else "The others voted you out. You can come back in %d seconds." % net.KICK_OUT, "was voted out")


func _tell_all() -> void:
	for id in net._client_ids():
		tell(id)
	told(can, _row(1))


func tell(id: int) -> void:
	net.vote_kick_show.rpc_id(id, can, _row(id))


# The vote as one player is told it: its number, whom it is about, how many said yes, how many it takes, the seconds left, and
# whether they can say something now (1), have (2), aren't asked (0), or are the one it is about (3).
func _row(id: int) -> Array:
	if _open.is_empty():
		return []
	var part := 3 if id == _open["who"] else 2 if id in _open["yes"] or id in _open["no"] else 1 if id in _open["voters"] else 0
	var voters: int = _open["voters"].filter(func(v: int) -> bool: return net.peers.has(v)).size()
	return [_open["n"], net.peers[_open["who"]]["name"], _open["yes"].size(), needed(voters), maxf(_open["ends"] - net.now(), 0.0), part]


# ---------- everyone ----------

func told(possible: bool, row: Array) -> void:
	can = possible
	shown = {}
	if row.size() == 6 and typeof(row[0]) == TYPE_INT and typeof(row[1]) == TYPE_STRING and [2, 3, 5].all(func(i): return typeof(row[i]) == TYPE_INT) \
			and typeof(row[4]) == TYPE_FLOAT and is_finite(row[4]):
		shown = {"n": row[0], "who": net.displayable_name(row[1].substr(0, 16)), "yes": row[2], "need": row[3],
				"ends": Time.get_ticks_msec() / 1000.0 + clampf(row[4], 0.0, 600.0), "part": row[5]}


func want(who_name: String) -> void:
	if not net.is_host and net.multiplayer.multiplayer_peer:
		net.vote_kick_ask.rpc_id(1, who_name)


func answer(yes: bool) -> void:
	if not net.is_host and shown.get("part", 0) == 1 and net.multiplayer.multiplayer_peer:
		shown["part"] = 2
		net.vote_kick_say.rpc_id(1, shown["n"], yes)
