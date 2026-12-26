# Which map comes next (Dec 25): the host picks it, everybody votes on three cards after a round, or it is a surprise.
# All of it is decided on the host (net_game.gd asks this each frame); the others are sent the cards and how many votes each
# has, and say which one they want. NOBODY is ever told who voted for what, the host's own screen included.
#
# The vote runs inside the countdown to the next round (net_game._tick_next_round): it opens as the countdown begins and
# closes with CLOSES seconds left, or as soon as everybody is ready. A tie, or no votes at all: chance picks, and it has
# picked before the cards start flashing. Then the map loads (the countdown is held for everybody who still builds it), and
# the last CLOSES seconds run. With too few players for a countdown there is no vote either.
extends RefCounted

const RealmData = preload("res://scripts/realm_data.gd")
const MapData = preload("res://scripts/map_data.gd")

enum { PICK, VOTE, SURPRISE }      # the host's setting: the numbers are saved, new ones go at the end
enum { WON, TIE, NOBODY }          # how a vote ended
const CALLED_OFF := -1
const CARDS := 3
const FEWEST := 3                  # maps in the pot, at least
const CLOSES := 10.0               # voting ends with this long left on the countdown
const LEAST := 10.0                # and lasts at least this long (a countdown set shorter than both gets longer)
const DRAW := 1.5                  # the draw after a tie, all of it
const SHOW := 1.8                  # the winner stands there before the map starts to load
const GAP := 0.2                   # one player's clicks count no closer together than this; the last one always does
const COUNTS_GAP := 0.1            # nor are the counts sent out more often

enum { NOT_YET, OPEN, CLOSING, DONE }
var net                            # net_game.gd, on the host
var how := VOTE                    # PICK, VOTE or SURPRISE
var state := NOT_YET
var cards: Array = []              # the paths on the cards
var chosen := ""                   # what comes next, while CLOSING
var chance := RandomNumberGenerator.new()
var _votes := {}                   # player -> card. It never leaves this script.
var _next_click := {}              # player -> when the next one may count
var _waiting := {}                 # player -> the last card they clicked sooner than that
var _voted := false                # a vote has been held since the last round
var _until := 0.0
var _say_at := 0.0
var _news := false


# ---------------------------------------------------------------- the pot

# Maps of the game's own that stay out of the pot (Ted, Dec 26): picked by hand as ever, and a host may still put a check
# mark on one, as on a community map.
const RESTING := ["res://maps/playground.json"]


static func in_pot(e: Dictionary, rotation: Dictionary) -> bool:
	if e["built_in"] and not e["path"] in RESTING:
		return not e["path"] in rotation.get("out", [])
	return e["path"] in rotation.get("in", [])


# The maps Surprise me and the vote may deal, from the host's list: {"out": built-in maps they took out, "in": community
# maps, and any of RESTING, they let in}. (Kept that way so that a new map of the game is in by itself.) `all`: what
# MapData.list_maps gives.
static func pot(rotation: Dictionary, all: Array) -> Array:
	var out: Array = all.filter(in_pot.bind(rotation))
	return out if out.size() >= FEWEST else all.filter(in_pot.bind({}))


static func clean_rotation(raw) -> Dictionary:
	var out := {"out": [], "in": []}
	if raw is Dictionary:
		for k in out:
			if raw.get(k) is Array:
				out[k] = raw[k].filter(func(p): return p is String)
	return out


# No public servers yet. Once there are, their list is the same for everybody (all of the game's own maps), and this says so.
static func rotation_locked() -> bool:
	return false


# Three different ones, never the one just played if there are others.
static func deal(paths: Array, last: String, rng: RandomNumberGenerator) -> Array:
	var left := paths.filter(func(p): return p != last)
	if left.size() < CARDS:
		left = paths.duplicate()
	var out := []
	while out.size() < CARDS and not left.is_empty():
		out.append(left.pop_at(rng.randi() % left.size()))
	return out


# ---------------------------------------------------------------- the vote itself

func open(paths: Array) -> void:
	cards = paths
	_clear()
	chosen = ""
	state = OPEN
	_news = false


func cast(id: int, card: int) -> bool:
	if state != OPEN or card < 0 or card >= cards.size() or _votes.get(id, -1) == card:
		return false
	_votes[id] = card
	_news = true
	return true


# A click that came in over the network. One that follows too soon waits its turn, and only the last of those is kept: a
# slow line may hand over two clicks at once, and the player's screen already shows the second.
func click(id: int, card: int, at: float) -> void:
	if state != OPEN or card < 0 or card >= cards.size():
		return
	_waiting[id] = card
	_count_clicks(at)


func _count_clicks(at: float) -> void:
	for id in _waiting.keys():
		if at >= _next_click.get(id, 0.0):
			if cast(id, _waiting[id]):
				_next_click[id] = at + GAP
			_waiting.erase(id)


func forget(id: int) -> void:
	_waiting.erase(id)
	_next_click.erase(id)
	_news = _votes.erase(id) or _news


func _clear() -> void:
	_votes.clear()
	_waiting.clear()
	_next_click.clear()


func counts() -> Array:
	var out := []
	for i in cards.size():
		out.append(_votes.values().count(i))
	return out


# [the card that won, how it won]
func result() -> Array:
	var n := counts()
	var most: int = n.max() if not n.is_empty() else 0
	var best := range(n.size()).filter(func(i): return n[i] == most)
	if best.is_empty():
		return [CALLED_OFF, NOBODY]
	return [best[chance.randi() % best.size()], NOBODY if most == 0 else WON if best.size() == 1 else TIE]


# ---------------------------------------------------------------- on the host, inside the countdown

# A new lobby after a round, or a round begins.
func reset() -> void:
	call_off()
	state = NOT_YET
	_voted = false


func call_off() -> void:
	if state == OPEN or state == CLOSING:
		_tell_done(CALLED_OFF, NOBODY, [])
	state = DONE
	_clear()


# The host picked a map by hand after all, or switched the vote off.
func picked_by_hand() -> void:
	if state != CLOSING:   # (that is the vote's own)
		call_off()


# The countdown waits: the winner is being shown.
func holds() -> bool:
	return state == CLOSING


# How long a countdown that begins now has to be. (And the vote opens with it.)
func seconds(usual: float) -> float:
	if how == VOTE and state == NOT_YET:
		var paths := deal(net.main.maps_in_the_pot(), net.main.map_path, chance)
		if paths.size() > 1:
			open(paths)
			print("[host] vote for the next map: %s" % ", ".join(PackedStringArray(paths.map(func(p): return p.get_file().get_basename()))))
			for id in net._client_ids():
				tell_open(id)
			net.main.online_vote_open(_shown(), counts())
		else:
			state = DONE
	return CLOSES if _voted else maxf(usual, CLOSES + LEAST) if state == OPEN else usual


# Every frame of the lobby. `on`: the countdown is there (running or held).
func tick(on: bool) -> void:
	var t: float = net.now()
	_count_clicks(t)
	if state == OPEN and not on:
		call_off()
		state = NOT_YET   # (too few players: with the third, it all begins again)
	elif state == OPEN and _news and t >= _say_at:
		_news = false
		_say_at = t + COUNTS_GAP
		for id in net._client_ids():
			net.s_vote_count.rpc_id(id, counts())
		net.main.online_vote_count(counts())
	elif state == CLOSING and t >= _until:
		state = DONE
		net.main.play_next_map(chosen)
	elif state == NOT_YET and how == SURPRISE and net._after_round and net.phase == "lobby":
		state = DONE
		var paths := deal(net.main.maps_in_the_pot(), net.main.map_path, chance)
		if not paths.is_empty():
			net.main.play_next_map(paths[0], true)


func close() -> void:
	_count_clicks(INF)   # (what is still waiting was clicked in time)
	var won := result()
	var n := counts()
	_clear()
	_voted = true
	chosen = cards[won[0]]
	state = CLOSING
	_until = net.now() + SHOW + (0.0 if won[1] == WON else DRAW)
	print("[host] the vote is over: %s (%s, %s)" % [chosen.get_file().get_basename(), ["most votes", "a tie", "nobody voted"][won[1]], n])
	_tell_done(won[0], won[1], n)


func _tell_done(card: int, end: int, n: Array) -> void:
	for id in net._client_ids():
		net.s_vote_done.rpc_id(id, card, end, n)
	net.main.online_vote_done(card, end, n)


func tell_open(id: int) -> void:
	if state == OPEN:
		net.s_vote_open.rpc_id(id, _shown(), counts())


# The cards as they are sent: [a built-in map's path or "", its name, who made it]. (Where a community map lies on the
# host's PC is nobody's business.)
func _shown() -> Array:
	return cards.map(func(p): return [p, net.main.map_name(p), ""] if p in MapData.BUILT_IN else ["", net.main.map_name(p), RealmData.head(p).get("by", "")])


# What a guest makes of the cards it is sent: as RealmData.card, or [] if they make no sense.
static func read_cards(sent: Array) -> Array:
	var out := []
	for c in sent.slice(0, CARDS):
		if not (c is Array and c.size() == 3 and c.all(func(w): return w is String)):
			return []
		var path: String = c[0] if c[0] in MapData.BUILT_IN else ""
		out.append(RealmData.card(path, MapData._text(c[1], "?", 40), MapData._text(c[2], "", 40)))
	return out


static func read_counts(sent: Array, many: int) -> Array:
	if sent.size() != many or not sent.all(func(n): return typeof(n) == TYPE_INT and n >= 0):
		return []
	return sent
