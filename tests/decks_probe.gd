# Testing only (tests/test_decks_net.sh, --movers-probe: movers_probe.gd hands over to it on that map): what the bots of that match do on the
# carousel and the merry-go-round of tests/test_decks_row.json, by the round's own clock, and what each game sees of it.
#   Ben, a demon who joined, becomes one of the two crates on the carousel's deck and stays it. Cal, an angel who joined, steps onto the
#   merry-go-round as the hunt begins, across from the crate on it, and stands still there. The host knocks the carousel's other crate a little
#   way over the deck, pulls its lever, and again: it stands for three seconds. Late joins after that. Then the host shoves the crate on the
#   merry-go-round off its rim.
# Everybody's own clock is off by a second or so (--clock-off): the decks are to go by the host's.
# All of it is measured on the decks as they are drawn, by their "Spin": where something is on a deck is where it would be with the deck unturned.
extends RefCounted

const Rides = preload("res://scripts/rides.gd")
const Carousel = preload("res://scripts/carousel.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const HIDE := 7.0           # (as test_decks_net.sh starts it: a guest isn't told how long the hunt was to be)
const HUNT := 43.0          # (3 s longer, and sooner, since the angels come down out of the sky first: arrivals.gd)
const OUT := 2.66            # m from the carousel's middle to its two crates, between its drum and its figures...
const BEN := PI / 12.0       # ...and how far round it they are, as the map has them: each between two figures
const CRATE := -PI / 12.0
const KNOCK := 13.0          # (the figure it slides past is up on its pole then)
const LIES := KNOCK + 2.5    # (it has come to rest by then, on every screen)
const STOP := 16.5
const RUN := 19.5
const SHOVE := 42.0          # (Late has seen Cal beside it for a while by then)
const TELL := 47.5
const SET_IN := 4.5          # s after it came in that Late's clock may still be put right in one go (rides.gd TRIP_SECS)
const CORNER := 0.64         # m from a crate's middle to its corners: turned too far or too little, those are off
const PERIODS := {"carousel": Carousel.PERIOD, "merry_go_round": MerryGoRound.PERIOD}

var main
var me := ""
var _done := {}
var _off := {}               # who -> [worst m, how many pictures, how many of them further off than 3 cm, where they belong, where they were in each, how they are to be turned]
var _lags := {"carousel": [], "merry_go_round": []}
var _saw := 0.0
var _set_till := -1          # (Late) how many of _lags are from its first SET_IN s
var _cal_since := 0.0
var _stood := 0.0


func setup(clock_off: float) -> void:
	# (The two old rides went by a clock of their own, read from this PC's time of day every 20 s; what still does is off as well.)
	Rides.now()
	Rides._offset += clock_off
	Rides._synced_at = INF


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func the(kind: String) -> Node3D:
	for r in main.get_tree().get_nodes_in_group("rides"):
		if r.get_meta("ride", "") == kind and r.can_process():
			return r
	return null


# (Late was told how much of the round was left before it built the map, and counts that down from after it: 2 s behind on a full PC, so it saw the
# crate that Cal goes by shoved off long before it took it to be time for that. It goes by when the round began, by the host's clock)
func _time() -> float:
	if me == "Late" and is_finite(Rides.round_zero) and not Rides.waiting:
		return Rides.host_now() - Rides.round_zero
	return HIDE - main.time_left if main.state != main.State.HUNTING else HIDE + HUNT - main.time_left


# The deck as it is drawn.
func _deck(kind: String) -> Node3D:
	return the(kind).get_node("Spin")


# Where on that deck something is, and how it is turned on it (a crate looks the same after a quarter turn).
func _on(kind: String, p: Vector3) -> Vector2:
	var q := _deck(kind).global_transform.affine_inverse() * p
	return Vector2(q.x, q.z)


func _turned(kind: String, b: Basis) -> float:
	return _quarter((_deck(kind).global_basis.orthonormalized().inverse() * b.orthonormalized()).get_euler().y)


static func _quarter(a: float) -> float:
	return wrapf(a, -PI / 4.0, PI / 4.0)


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, -sin(a))


func _to(p, at: Vector3, near: float) -> bool:
	var way: Vector3 = at - p.global_position
	way.y = 0.0
	if way.length() < near:
		p.test_input = {}
		return true
	p.rotation.y = atan2(-way.x, -way.z)
	p.test_input = {"dir": Vector2(0, -1)}
	return false


func step(p) -> void:
	p.test_input = {}
	me = main.my_name
	var t := _time()
	if the("carousel") == null or the("merry_go_round") == null or main.props.size() < 3:
		return
	if main.net.is_host:
		if _once("knock", t > KNOCK):   # (away from Ben, and a little inward: past the next figure's legs)
			var away := Vector3(sin(CRATE), 0.0, cos(CRATE)) * 2.0 - _dir(CRATE) * 0.3
			main.knock_prop(0, _deck("carousel").global_basis * away * PropLib.shove_mass("crate"))
		if _once("stop", t > STOP) or _once("run", t > RUN):
			print("decks-probe: lever at %.1f" % t)
			for tr in PowerLinks.all_triggers():
				if "lever" in tr.kind and tr.can_process():
					main.net._power_now(tr)
		if _once("shove", t > SHOVE):
			var out: Vector3 = main.props[2].global_position - the("merry_go_round").global_position
			out.y = 0.0
			main.knock_prop(2, out.normalized() * 6.0 * PropLib.shove_mass("crate"))
	elif main.role == "demon":
		if p.possessed_type == "" and t < 8.0 and _once("possess %d" % int(t * 2.0), t > 2.5):   # (asked again: a PC too busy missed the first)
			p.skill_used.emit("possess", p.global_position, Vector3.FORWARD, main.props[1].global_position, 1)
		if _once("rides", t > 5.0 and (p.possessed_type != "" or t > 8.5)):
			print("decks-probe: %s is a %s, %.2f m from the carousel's middle" % [me, p.possessed_type, _on("carousel", p.global_position).length()])
	elif main.state == main.State.HUNTING and me == "Cal":
		_step_on(p, t)


# Cal: from the side where the crate isn't, straight for the middle, and he stops halfway there.
func _step_on(p, t: float) -> void:
	var middle := the("merry_go_round").global_position
	if _done.has("on"):
		return
	if _once("lost", t > 30.0):
		print("decks-probe: Cal is still at %s" % p.global_position.snapped(Vector3.ONE * 0.01))
	if not _done.has("off you go"):
		if _to(p, middle + Vector3(0, 0, 2.8), 0.15) and (main.props[2].global_position - middle).normalized().z < -0.6:
			_done["off you go"] = true
	elif p.is_on_floor() and p.global_position.y > MerryGoRound.TOP - 0.05 and _on("merry_go_round", p.global_position).length() < 1.05:
		_done["on"] = true
		print("decks-probe: Cal is on at %.1f" % t)
	else:
		_to(p, middle, 0.1)
		p.test_input["sneak"] = true


# Each picture, after everything has been put where it is drawn (movers_probe.gd After).
func watch() -> void:
	if main.net == null or not main.in_online_round() or main.props.size() < 3 or the("carousel") == null or the("merry_go_round") == null or Rides.waiting:
		return
	var t := _time()
	var here := Time.get_ticks_msec() / 1000.0
	if _saw == 0.0:
		_saw = here
	# (Late has it all from the start: how often the lever was pulled comes with the goods)
	if here > _saw + (0.3 if me == "Late" else 2.5) and t < TELL:
		_look(t)
	if t > RUN + 1.5 and t < TELL:
		if _set_till < 0 and here > _saw + SET_IN:
			_set_till = _lags["carousel"].size()
		for kind: String in _lags:
			_lags[kind].append(fposmod(_deck(kind).rotation.y / TAU * PERIODS[kind] - Time.get_unix_time_from_system(), PERIODS[kind]))
	if _once("stands", t > STOP + 1.2):
		_stood = _deck("carousel").rotation.y
	if _once("stood", t > RUN - 0.2):
		_stood = absf(wrapf(_deck("carousel").rotation.y - _stood, -PI, PI))
	if _once("tell", t > TELL):
		_tell()


func _look(t: float) -> void:
	var crate: Node3D = main.props[0]
	var on := _on("carousel", crate.global_position)
	if t > LIES:
		_seen("crate", on, _turned("carousel", crate.global_basis))
	var ours: Node3D = main.player
	var them := []   # [where they are drawn, their look, what they look like, their team]
	for r in main.net.remotes.values():
		if is_instance_valid(r) and r.visible and r._has_state and r._visual:
			them.append([(r._visual as Node3D).global_position if r.snap else r.global_position, (r._visual as Node3D).global_basis, r.form, r.role])
	them.append([ours.global_position, ours.visual_root.global_basis, ours.possessed_type, main.role])
	for e: Array in them:
		if e[2] == "crate" and t > 5.5 and (t < KNOCK - 0.3 or t > LIES):
			# (as the map has the two of them; after the knock the crate they go by lies somewhere else on the deck)
			if t < KNOCK or not _off.has("Ben"):
				_off.get_or_add("Ben", [0.0, 0, 0, _flat(_dir(BEN) - _dir(CRATE)) * OUT, [], BEN])
			if t > LIES and _once("Ben goes by it", true):
				_off["Ben"][3] = _on("carousel", e[0]) - on
				_off["Ben"][4] = []
			_seen("Ben", _on("carousel", e[0]) - on, _turned("carousel", e[1]))
		elif e[3] == "angel" and t > HIDE + 3.0 and t < SHOVE - 1.5 and (e[0] as Vector3).y > MerryGoRound.TOP - 0.1:
			var at := _on("merry_go_round", e[0])
			if at.length() < MerryGoRound.R:
				if _cal_since == 0.0:
					_cal_since = t
				if t > _cal_since + (1.5 if me != "Late" else 0.3):   # (he has just stepped up, and comes to a stop)
					_seen("Cal", at - _on("merry_go_round", main.props[2].global_position))


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


# `at`: where on the deck they are (Ben and Cal: from the crate they go by). Where they are first seen is where they belong, if it isn't known.
func _seen(who: String, at: Vector2, turn := 0.0) -> void:
	if not _off.has(who):
		_off[who] = [0.0, 0, 0, at, [], turn]
	var o: Array = _off[who]
	o[4].append(at)
	o[1] += 1
	var by := maxf(at.distance_to(o[3]), absf(_quarter(turn - o[5])) * CORNER)
	if by > 0.03:
		o[2] += 1
	o[0] = maxf(o[0], by)


# In its first seconds Late's clock may be off by one and the same, and then right: [in how many goes it was put right, how many pictures till then, by how much].
# (Eight pictures running that agree are a clock; one or two by themselves are the PC hanging)
static func _put_right(by: Array, mid: float) -> Array:
	var goes := 0
	var till := 0
	var most := 0.0
	var at := INF
	var i := 0
	while i + 8 <= by.size():
		var now := _middle(by.slice(i, i + 8))
		if by.slice(i, i + 8).all(func(l: float) -> bool: return absf(l - now) < 0.01):
			if at < INF and absf(now - at) > 0.03:
				goes += 1
			at = now
			if absf(now - mid) > 0.03:
				till = i + 8
				most = maxf(most, absf(now - mid))
		i += 1
	return [goes, till, most]


# (not the last picture's: a PC that runs four games may hang in just that one)
static func _middle(all: Array) -> float:
	all.sort()
	return all[all.size() / 2]


func _tell() -> void:
	var lag := {}
	var sets := [0, 0, 0.0]   # (Late: how often its clock was put right in one go, for how many pictures it was off till then, and by how much)
	for kind: String in _lags:   # (the middle one of all, and how many are off it: then it doesn't go by any clock)
		var all: Array = _lags[kind]
		if all.is_empty():
			return
		var first: float = all[0]
		var by := all.map(func(l: float) -> float: return wrapf(l - first, -PERIODS[kind] * 0.5, PERIODS[kind] * 0.5))
		var mid := _middle(by.duplicate())
		if me == "Late" and _set_till > 0:
			var now: Array = _put_right(by.slice(0, _set_till), mid)
			sets = [maxi(sets[0], now[0]), maxi(sets[1], now[1]), maxf(sets[2], now[2])]
			by = by.slice(now[1])
		lag[kind] = [fposmod(first + mid, PERIODS[kind]), by.filter(func(l: float) -> bool: return absf(l - mid) > 0.03).size()]
	print("decks-lag carousel %.3f merry-go-round %.3f in %d pictures (%d and %d over 0.03 s)" % [lag["carousel"][0], lag["merry_go_round"][0], _lags["carousel"].size(),
			lag["carousel"][1], lag["merry_go_round"][1]])
	print("decks-set %d times, off for %d pictures till then, by %.3f s" % sets)
	print("decks-stood %.4f" % _stood)
	for who: String in _off:
		var o: Array = _off[who]
		print("decks-seen %s %.3f m off in %d pictures (%d over 3 cm)" % [who, o[0], o[1], o[2]])
		print("decks-gap %s %.3f %.3f" % [who, _middle(o[4].map(func(v: Vector2) -> float: return v.x)), _middle(o[4].map(func(v: Vector2) -> float: return v.y))])
	var lies: Vector3 = main.props[2].global_transform * Vector3(0, PropLib.height("crate") * 0.5, 0)
	print("decks-shoved %.3f %.3f %.3f" % [lies.x, lies.y, lies.z])
