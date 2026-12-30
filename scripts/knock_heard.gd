# What everybody else hears and sees as somebody disguised as a loose prop comes down, runs into something or goes over (Dec 26: a real prop
# thuds and raises dust on every screen, somebody who looks like one did so on their own alone).
#
# Nobody sends a thud. Every screen works it out for itself, as it does for a real prop: the prop's own code (knock.gd) goes along unseen
# with what is drawn (remote_player.gd), one word of where they are after the other, and says when and how hard it lands.
# Word of them comes a tenth of a second before it is drawn, so each stretch is known, and has been compared with where they really went,
# by the time it is seen: only a stretch that the prop would have gone just so is heard. Whoever walks, jumps or flies by themselves
# goes otherwise and makes no thud, as ever.
# (Dec 27: something else was in its way that is somewhere else by now, and we lost track of it: not a sound, where a real one thuds. So once we
# know that it was shoved, and it goes another way than we can work out, it is heard by what is seen: _by_eye.)
#
# How hard they were shoved is known from the blast itself (main.gd _blast_props), or by the word that goes out for everything that gets a
# shove, a real prop or not (main.gd _tell_shove). What only falls, with nothing under it any more, needs no word.
extends RefCounted

const Knock = preload("res://scripts/knock.gd")
const Shoved = preload("res://scripts/shoved.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Rides = preload("res://scripts/rides.gd")

# All first guesses.
const NEAR := 0.05          # m from where the prop would be, and it is that shove...
const TURNED := 0.12        # ...radians
const ASIDE := 0.35         # m: this far off sideways it goes on from there (their body met something the prop didn't: shoved.gd)...
const ASIDES := 4           # ...so often running
const WAITS := 2.5          # s a shove waits to be seen: they hear of it first, and then we of them
const REACH := 0.7          # m from where it was to somebody it may be meant for
const LONGEST := 0.5        # s without a word of them: nobody knows what they did meanwhile
const STILL := 0.002        # m, and radians x 5: they lie still
const RING_BY := 0.55       # s a knocked instrument waits to be seen to go, at most (as net_game.gd held_disguises has it for the worst line)
const RING_LATE := 0.3      # ...and they may have gone so long before word of it comes
const STIRS := 0.004        # m, and radians x 5: a shove that moves it less than that nobody sees (a blessing from straight above)...
const STIRS_IN := 9         # ...steps

var _who: Node3D            # remote_player.gd
var _type := ""
var _k: Node = null         # the prop that goes along
var _was := []              # the last word of them it has gone by
var _lay := false           # they lay still till then
var _still := 0             # ...for so many words
var _rise := 0.0            # m their foot stands higher than its (a slope: shoved.gd)
const RISES := 0.08         # ...and by how much that changes from one word to the next, at most
var _belt_from := -1.0      # the belts' clock, over the stretch in hand (-1: they are on none)
var _belt_till := -1.0
var _asides := 0
var _aside := false
var _shoved := false        # ...by a shove, not just down from what went from under them
var _astray := {}           # as it would be by now if nothing had put it aside: their body loses a few cm to what it runs into, and catches up (shoved.gd)
var _bump := []             # ...the thud of what stopped them there, if it did
var _eye := {}              # we go by what is seen of them: how fast they went by the last word ("v"), and so on
var _pushes := []           # [[a shove, till when (our clock)], ...]: not seen yet
var _missed := []           # they set off, and nothing says why: from there, and what came since
var _tips := {}             # ...it may be this (_how_it_tips)
var _asked := false
var _then := []             # [[when it is to be heard, how loud (0: that is dust), where the dust rises, from its middle, and where that is], ...]
var _voice: AudioStreamPlayer3D
var _rings := []            # [[a knocked instrument (net_game.gd knocked_there), till when it waits (our clock), when it is to be heard (theirs; INF: they aren't seen to go yet), whether it may go at all has been looked at], ...]
var _set_off := -INF        # when they last went, or got another shove on the way
var _rung := true           # ...and that has been heard
var _drawn := -INF          # the moment they are drawn at
var _touched := []          # they look like a ball: the last thuds there have been, theirs or by its own code (ball_seen.gd finds each touch on the floor)


func _init(who: Node3D, type: String) -> void:
	_who = who
	_type = type


# They may have got this shove.
func may_go(push: Vector3) -> void:
	if push == Vector3.ZERO:
		return   # (that is always looked for)
	_pushes.append([push, _who._here() + WAITS])
	if _pushes.size() > 8:
		_pushes.pop_front()
	_over_again()   # (word of it comes after they are seen to go)


# They look like an instrument, and it is knocked (Dec 27). The word of it comes at once, but their own game has to hear of the shove first and then
# we of them: a real one sounds as it goes, and they would have sounded a quarter of a second before they went. So it waits till they are seen to go.
# (Set off here by the shove itself, they are seen to go at once: shove_seen.gd. Then it is heard at once.)
func rings(ring: Dictionary) -> void:
	if _who.set_off_for() < RING_LATE:
		_rings_now(ring)
		return
	_rings.append([ring, _who._here() + RING_BY, INF, false])
	if not _rung and _set_off > _drawn - RING_LATE:   # (they went already)
		_goes_at(_set_off)


# They have just been set off here (the word of a blast's sound may come before the blast).
func set_off_here() -> void:
	for r: Array in _rings:
		_rings_now(r[0])
	_rings.clear()


func _rings_now(ring: Dictionary) -> void:
	if not ring["heard"]:
		ring["heard"] = true
		ring["sound"].call()


# They went at that moment of theirs, or got another shove then.
func _goes_at(t: float) -> void:
	if absf(t - _set_off) > 0.001:
		_rung = false
	_set_off = t
	for r: Array in _rings:
		if r[2] == INF and not _rung:
			r[2] = t
			_rung = true
			return


func _ring() -> void:
	for r: Array in _rings:
		var ring: Dictionary = r[0]
		if ring["heard"]:
			continue
		# (up against a wall, say, it won't be seen to go at all: the real one sounds at once all the same)
		if r[2] == INF and not r[3] and ring["alone"] and _lay and _k == null and not _pushes.is_empty():
			r[3] = true
			if not _stirs(_pushes[-1][0]):
				r[1] = -INF
		if _drawn >= r[2] or r[2] == INF and _who._here() >= r[1] \
				or ring["twins"].any(func(p: Array) -> bool:   # (it was the real one beside them, whether it can go or not)
					return is_instance_valid(p[0]) and (not p[2] and p[0].has_node("Knock") or not p[0].global_transform.is_equal_approx(p[1]))):
			ring["heard"] = true
			ring["sound"].call()
	_rings = _rings.filter(func(r: Array) -> bool: return not r[0]["heard"])


# Lying as they do, would it be seen to go by that shove?
func _stirs(push: Vector3) -> bool:
	_stand_in(_was, false)
	var from: Transform3D = _k.shown()
	_gets(push)
	var goes := false
	for i in STIRS_IN:
		_k.step(1.0 / Engine.physics_ticks_per_second)
		var to: Transform3D = _k.shown()
		if to.origin.distance_to(from.origin) > STIRS or to.basis.get_rotation_quaternion().angle_to(from.basis.get_rotation_quaternion()) > STIRS * 5.0:
			goes = true
			break
	_free()
	return goes


# They set off, and only now it is known why: over all that once more.
func _over_again() -> void:
	if _missed.is_empty():
		return
	var again := _missed
	_missed = []
	_eye = {}
	_was = again[0]
	_lay = true
	for s: Array in again.slice(1):
		_on_to(s)


# With nothing under their middle any more, but something that has an edge of them still, they tip off that: as prop_settle.gd works it out for
# a real one, and for them in their own game (player.gd _tip_off).
func _how_it_tips(from: Array) -> void:
	var me := self   # (still there when it is done)
	var game := _who.get_tree().get_first_node_in_group("main_game")
	var lay := Transform3D(Basis(Vector3.UP, from[2]), from[1]) * (from[3] as Transform3D)
	lay.origin = lay * (Vector3.UP * PropLib.height(_type) * 0.5)
	var way: Dictionary = await game.fall_of(_who, [], lay) if game != null and game.has_method("fall_of") else {}
	if is_instance_valid(me._who) and not me._missed.is_empty() and is_same(me._missed[0], from):
		me._tips = way
		me._asked = true
		me._over_again()
		me._asked = false


# Another picture: they are drawn as they were at `now` (by their clock), `mid` is the middle of that. (`heard`: that much of it has been heard
# already, as they were set off by the word of the shove itself: shove_seen.gd)
func drawn(snaps: Array, now: float, mid: Vector3, heard := false) -> void:
	_pushes = _pushes.filter(func(p: Array) -> bool: return p[1] > _who._here())
	for s: Array in snaps:
		if _was.is_empty() or s[0] > _was[0] + 0.0001:
			_on_to(s.duplicate())
	_drawn = now
	if not _rings.is_empty():
		_ring()
	if _who.ball != null:
		_bounces()
	while not _then.is_empty() and now >= _then[0][0]:
		var e: Array = _then.pop_front()
		if _who._vanished or heard or _who.ball != null and _been_heard(e):
			continue
		if e[1] > 0.0:
			if _voice == null:
				_voice = Knock.thud_voice()
				_who.add_child(_voice)
				_voice.top_level = true
			_voice.global_position = mid
			Knock.thud(_voice, _type, e[1])
		else:
			Knock.dust(_who.get_tree(), mid + e[2] if snaps[-1][4] >= 0.0 else e[3], _type)   # (on a belt it is further on by now)
	if _voice != null and _voice.playing:
		_voice.global_position = mid


# A ball comes down on the floor again and again, also after a jump or off a ledge, where nobody shoved it. Each of those is heard, as a real one's is.
func _bounces() -> void:
	var all: Array = _who.ball.thuds
	if all.is_empty():
		return
	for t: Array in all:
		_then.append([t[0], minf(t[1] / 10.0, 1.0), Vector3.ZERO, Vector3.ZERO])
	all.clear()
	_then.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


# (found by both, or gone over once more: _over_again)
const SAME := 0.05           # s
func _been_heard(e: Array) -> bool:
	if e[1] <= 0.0:
		return false
	# (a wall and the floor at the same moment: the louder of the two, as knock.gd _thump has it)
	var lasts := maxf(Knock.thud_lasts(_type), SAME)
	if _touched.any(func(t: Array) -> bool: return e[0] - float(t[0]) < lasts and e[1] < t[1] * 1.05 or absf(e[0] - float(t[0])) < SAME and e[1] < t[1] * 1.3) \
			or _then.any(func(t: Array) -> bool: return absf(t[0] - float(e[0])) < SAME and e[1] < t[1]):
		return true
	_touched.append(e)
	if _touched.size() > 12:
		_touched.pop_front()
	return false


func end() -> void:
	_let_go()
	for r: Array in _rings:   # (something else by now: what was knocked is heard)
		if not r[0]["heard"]:
			r[0]["heard"] = true
			r[0]["sound"].call()
	_rings = []
	if is_instance_valid(_voice):
		_voice.finished.connect(_voice.queue_free)   # (what is heard is heard to its end)
		if not _voice.playing:
			_voice.queue_free()


# ---------------------------------------------------------------- one word of them after the other

func _on_to(s: Array) -> void:
	var from := _was
	_was = s
	if from.is_empty():
		return
	var steps := roundi((float(s[0]) - float(from[0])) * Engine.physics_ticks_per_second)
	if steps <= 0:
		_was = from
		return
	if steps > LONGEST * Engine.physics_ticks_per_second:
		_let_go()
		return
	if not _missed.is_empty():
		_missed.append(s)
		if float(s[0]) - float(_missed[0][0]) > LONGEST:
			_missed = []
	if not _eye.is_empty():
		_by_eye(from, s, steps)
		return
	if _k != null:
		var went: Vector3 = _k.vel
		var lay: bool = _k.grounded and went.length() < SLOW
		if not _goes_on(from[0], s, steps):
			_let_go()
			if lay:
				_goes_at(from[0])
			if lay and _tilts(from, s) > 0.01 or not lay and (_shoved or went.y < -HITS):
				_look(from, s, steps, went)   # (come to rest over an edge it tips off that at once, slowly: player.gd _come_to_rest)
			elif lay:
				_sets_off(from, s, steps)
		return
	var at := _carried(from, s)
	if _gap(at[0], _turn(at[1], from[3]), s) < 1.0:
		_lay = true
		_still += 1
	elif _lay:
		_lay = false
		_goes_at(from[0])
		from[1] = at[0]
		from[2] = at[1]
		_sets_off(from, s, steps)
		_still = 0
	else:
		_still = 0


# On a belt or in a cabin, where it has had them by the next word: [where, which way they face].
func _carried(from: Array, s: Array) -> Array:
	if from[4] < 0.0 or _who._by_now(from).is_empty():
		return [from[1], from[2]]
	var xf := Rides.aboard_now(from[5], s[4] if s[4] >= 0.0 else from[4] + s[0] - from[0])
	return [xf.origin, from[2] + wrapf(xf.basis.get_euler().y - from[2], -PI, PI)]


static func _turn(yaw: float, pose: Transform3D) -> Quaternion:
	return (Basis(Vector3.UP, yaw) * pose.basis).get_rotation_quaternion()


# Did they stir at all? (below 1: no)
static func _gap(at: Vector3, turn: Quaternion, s: Array) -> float:
	return maxf(at.distance_to(s[1]) / STILL, turn.angle_to(_turn(s[2], s[3])) / (STILL * 5.0))


# From lying still: which shove was it, and at which step did it come?
func _sets_off(from: Array, s: Array, steps: int) -> void:
	var best := 1.0
	var how := []
	var nearly := []     # [push, step]: ...if something was in its way at once
	var nearest := ASIDE
	var holds := false   # something is still under them, but not under their middle
	for push: Variant in _pushes.map(func(p: Array) -> Vector3: return p[0]) + [_tips if not _tips.is_empty() else Vector3.ZERO]:
		_stand_in(from, not push is Vector3 or push == Vector3.ZERO)
		if push is Vector3 and push == Vector3.ZERO:
			holds = _k.half_held(_who)
		_gets(push)
		for i in steps:
			_k.step(1.0 / Engine.physics_ticks_per_second)
			var off := _off(s)
			if off < best:
				best = off
				how = [push, i + 1]
			var by := _apart(s) * Vector3(1, 0, 1)
			if push is Vector3 and push != Vector3.ZERO and by.length() < nearest:
				nearest = by.length()
				nearly = [push, i + 1]
		_free()
	_tips = {}
	# (tipping off something starts as slowly as falling straight: which of the two it is shows by how it would tip)
	var tips: bool = holds and not _asked and (how.is_empty() or how[0] == Vector3.ZERO)
	if how.is_empty() and not nearly.is_empty() and _put_aside_at_once(from, s, steps, nearly):
		return
	if how.is_empty() or tips:
		_missed = [from, s]
		if tips:
			_how_it_tips(from)
		elif _looks_shoved(from, s) or _asked and _tilts(from, s) > 0.01:
			_missed = []
			_look(from, s, steps, Vector3.ZERO)
		return
	_stand_in(from, not how[0] is Vector3 or how[0] == Vector3.ZERO)
	_shoved = how[0] is Vector3 and how[0] != Vector3.ZERO
	_go(from[0], steps - how[1], how[0], how[1])
	_k.rode_at = s[4]
	_seen(how[0])
	_still_at_it(s)


# (a shove whose first words were lost on the way: by the next one they had it, and had been put aside by what they ran into as well)
func _put_aside_at_once(from: Array, s: Array, steps: int, how: Array) -> bool:
	var tells := _then.size()
	_stand_in(from, false)
	_go(from[0], steps - how[1], how[0], how[1])
	_astray = _k.as_it_is()
	_k.set_aside(_apart(s) * Vector3(1, 0, 1), float(how[1]) / Engine.physics_ticks_per_second)
	if _off(s) >= 1.0:
		_free()
		_then.resize(mini(_then.size(), tells))
		return false
	_asides = 1
	_aside = true
	_shoved = true
	_k.rode_at = s[4]
	_seen(how[0])
	return _still_at_it(s)


# A shove, or a fall that is worked out already.
func _gets(push: Variant) -> void:
	if push is Vector3:
		_k.hit(push)
	else:
		_k.follow(push["keys"], push["offset"])
		_k.grounded = false


# It goes along: would the prop have gone there?
func _goes_on(t: float, s: Array, steps: int) -> bool:
	var before: Dictionary = _k.as_it_is()
	var risen := _rise
	var tells := _then.size()
	# (the belts' clock: theirs, where they are said to ride, and else on from there)
	_belt_from = _k.rode_at if _k.rode_at >= 0.0 else s[4]
	_belt_till = s[4] if s[4] >= 0.0 or _belt_from < 0.0 else _belt_from + s[0] - t
	_go(t, 0, null, steps)
	if _off(s) < 1.0:
		_astray = {}
		_bump = []
		return _still_at_it(s)
	# (back where it would be if nothing had been in their way?)
	var alone: Dictionary = _k.as_it_is()
	if not _astray.is_empty():
		_back_to(before, risen, tells)
		_k.be_as(_astray)
		_go(t, 0, null, steps)
		if _off(s) < 1.0:
			_astray = {}
			_then.erase(_bump)   # (nothing did)
			_bump = []
			return _still_at_it(s)
		alone = _k.as_it_is()
	_astray = alone
	# (another shove on the way?)
	var best := 1.0
	var how := []
	for p: Array in _pushes:
		for i in steps:
			_back_to(before, risen, tells)
			_go(t, i, p[0], steps - i)
			var off := _off(s)
			if off < best:
				best = off
				how = [p[0], i]
	_back_to(before, risen, tells)
	if not how.is_empty():
		_shoved = true
		_astray = {}
		_bump = []
		_go(t, how[1], how[0], steps - how[1])
		_seen(how[0])
		_goes_at(t + float(how[1]) / Engine.physics_ticks_per_second)
		return _still_at_it(s)
	_go(t, 0, null, steps)
	var flat := _apart(s) * Vector3(1, 0, 1)
	var secs := float(steps) / Engine.physics_ticks_per_second
	_k.set_aside(flat, secs, _asides > 0)
	if _then.size() == tells:
		_stopped(t + secs * 0.5)
	_asides += 1
	_aside = true
	if flat.length() < ASIDE and _asides <= ASIDES and _off(s) < 1.0:
		return _still_at_it(s)
	_then.resize(mini(_then.size(), tells))
	return false


# Put aside again and again it has lost more than half of the speed it would have if nothing had been in its way: so it ran into something, and that thuds.
func _stopped(at: float) -> void:
	var free := (_astray["vel"] as Vector3) * Vector3(1, 0, 1)
	if not _bump.is_empty() or free.length() < HITS or _k.vel.dot(free.normalized()) > free.length() * 0.45:
		return
	_k.tell = func(loud: float, _dust: Vector3) -> void:
		_bump = [at, loud, Vector3.ZERO, Vector3.ZERO]
		_then.append(_bump)
	_k._thump(minf(free.length() / 6.0, 1.0))   # (as knock.gd bounce_off)
	_k.tell = _nothing


func _back_to(before: Dictionary, risen: float, tells: int) -> void:
	_k.be_as(before)
	_rise = risen
	_then.resize(mini(_then.size(), tells))


func _still_at_it(s: Array) -> bool:
	_rise = _rises(s)
	_asides = _asides if _aside else 0
	_aside = false
	if _k.resting:
		_free()
		_lay = true
	return true


func _seen(push: Variant) -> void:
	for i in _pushes.size():
		if push is Vector3 and _pushes[i][0] == push:
			_pushes.remove_at(i)
			return


# ---------------------------------------------------------------- by eye

# All first guesses.
const EYE_MOST := 6.0       # s at most
const TOO_FAST := 30.0      # m/s: they are somewhere else (a portal)
const LANDS := 3.0          # m/s, as in knock.gd: slower than that it comes down without a thud
const HITS := 1.5           # ...and runs into things
const SLOW := 0.5           # m/s: it lies there, or as good as
const STILLS := 5           # words they must have lain still (at the top of a jump they do for one or two)
const DOWN := 0.15          # m: if it came down that far without a thud, it thuds as it comes to rest (as loud as knock.gd says for that)
const LAST := 0.2           # s a fall that is worked out goes on when nothing is seen to move any more
const TIPS := 0.25          # s from the shove on: nothing goes over sooner than that (it only leans to where it goes)
const EVEN := 3             # words after one another at which nothing slows them down: they walk

# They set off as that shove would send them, though not just so.
func _looks_shoved(from: Array, s: Array) -> bool:
	var by := (s[1] - from[1] as Vector3)
	if _still >= STILLS and by.y < -0.02 and Vector2(by.x, by.z).length() < -by.y * 0.5:
		return true   # (nobody falls by himself who lay still)
	for p: Array in _pushes:
		var way := (p[0] as Vector3) * Vector3(1, 0, 1)
		if way.length() > 0.5 and (by * Vector3(1, 0, 1)).length() > 0.02 and way.angle_to(by * Vector3(1, 0, 1)) < 0.6:
			_seen(p[0])
			return true
	return false


# `went`: how fast it was by the last word.
func _look(from: Array, s: Array, steps: int, went: Vector3) -> void:
	if from[4] >= 0.0 or s[4] >= 0.0:
		return   # (on a belt: that takes them along)
	_eye = {"v": went, "turns": 0.0, "for": 0.0, "even": 0, "hit": INF, "stood": _up(from), "free": 2 if went.y < -0.5 else 0, "down": 0.0, "by": went.y, "secs": 0.0,
			"tips": TIPS if went == Vector3.ZERO else 0.0}
	_by_eye(from, s, steps)


static func _tilts(from: Array, s: Array) -> float:
	return (from[3] as Transform3D).basis.orthonormalized().y.angle_to((s[3] as Transform3D).basis.orthonormalized().y)


static func _up(s: Array) -> float:
	return (s[3] as Transform3D).basis.orthonormalized().y.y


func _by_eye(from: Array, s: Array, steps: int) -> void:
	var secs := float(steps) / Engine.physics_ticks_per_second
	var by := s[1] - from[1] as Vector3
	var v := by / secs
	var was: Vector3 = _eye["v"]
	var flat := Vector3(v.x, 0, v.z)
	var flat_was := Vector3(was.x, 0, was.z)
	var turns := _tilts(from, s) / secs
	_eye["for"] += secs
	_eye["hit"] += secs
	var ball: bool = _who.ball != null   # (its touches on the floor: _bounces. Here only what it runs into)
	if s[4] >= 0.0 or v.length() > TOO_FAST or _eye["for"] > EYE_MOST or v.y > HITS and _eye["hit"] > 0.2 and not ball:
		_eye = {}   # (a jump, or a portal: that is they themselves)
		return
	if _gap(from[1], _turn(from[2], from[3]), s) < 0.1:   # (what comes down over an edge is slow at the end: till it really lies)
		if _eye["down"] > DOWN and not ball:
			_heard_at(from[0] + LAST, 0.5)   # (it came down slowly, over the edge of something: knock.gd follow)
		_eye = {}
		_lay = true
		return
	var lands: float = -was.y
	_eye["down"] -= by.y
	# (falling freely till then, two words long, and slower now: what tips off an edge comes down slower than that all the way)
	if _eye["free"] >= 2 and not ball and was.y < -0.5 and v.y > was.y - Knock.GRAVITY * secs * 0.4:
		# (when was it down, for it to be where it is by now? A quarter of its speed it hops up again with: knock.gd)
		var t := 0.0
		var best := INF
		for i in steps + 1:
			var till := float(i) / Engine.physics_ticks_per_second
			var up := (lands + Knock.GRAVITY * till) * 0.25 * (secs - till) - Knock.GRAVITY * (secs - till) * (secs - till) * 0.5
			var off := absf(maxf(up, 0.0) - lands * till - Knock.GRAVITY * till * till * 0.5 - by.y)
			if off < best:
				best = off
				t = till
		lands += Knock.GRAVITY * t
		if lands > LANDS:
			_heard_at(from[0] + t, minf(lands / 10.0, 1.0))
	elif flat_was.length() > HITS and flat.length() < flat_was.length() and (flat_was - flat).length() > flat_was.length() * 0.5 + Knock.FRICTION * secs:
		_heard_at(from[0] + secs * 0.5, minf(flat_was.length() / 6.0, 1.0))
	var a_roller: bool = PropLib.TYPES.get(_type, {}).get("round", false)   # (never goes over: it rolls, and stops as it likes)
	if not a_roller and _eye["turns"] > 1.5 and turns < _eye["turns"] * 0.3 and _eye["for"] > _eye["tips"]:   # (over it went)
		var over: bool = _up(s) < 0.7 and _eye["stood"] >= 0.7
		_heard_at(from[0] + secs * 0.5, 0.8 if over else 0.6)
		if over:
			var lay := Transform3D(Basis(Vector3.UP, s[2]), s[1]) * (s[3] as Transform3D)
			var mid := lay * (Vector3.UP * PropLib.height(_type) * 0.5)
			var at := Vector3(lay.origin.x, s[1].y, lay.origin.z)
			_then.append([from[0] + secs * 0.5, 0.0, at - mid, at])
		_eye["stood"] = _up(s)
	# (what slides or rolls gets slower: who doesn't is on his feet)
	var level := absf(v.y) < 0.3 and absf(was.y) < 0.3 and turns < 0.3
	var slows := (Knock.ROLL_FRICTION if a_roller or _up(s) < 0.7 else Knock.FRICTION) * secs * 0.4
	_eye["even"] = _eye["even"] + 1 if level and flat.length() > 0.5 and flat.length() > flat_was.length() - slows else 0
	if _eye["even"] >= EVEN:
		_eye = {}
		return
	_eye["turns"] = turns
	var faster: float = Knock.GRAVITY * (secs + _eye["secs"]) * 0.5   # (than in the stretch before, if it falls freely)
	var by_now: float = maxf(v.y, _eye["by"] - faster) - Knock.GRAVITY * secs * 0.5   # (their body, held up by an edge, comes down after it at once)
	_eye["free"] = _eye["free"] + 1 if v.y - _eye["by"] < -0.85 * faster else 0
	_eye["by"] = v.y
	_eye["secs"] = secs
	_eye["v"] = Vector3(v.x, by_now if _eye["free"] > 0 else v.y, v.z)


func _heard_at(t: float, loud: float) -> void:
	if _eye["hit"] < Knock.THUD_FOR * sqrt(PropLib.mass(_type)):
		return
	_eye["hit"] = 0.0
	_eye["down"] = 0.0
	_then.append([t, loud, Vector3.ZERO, Vector3.ZERO])


# From their moment `t` on: `wait` steps as it goes, a shove, and `more` steps. What it would say on the way is kept.
func _go(t: float, wait: int, push: Variant, more: int) -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	for i in wait + more:
		if i == wait and push != null:
			_gets(push)
		if i < wait and _k.fresh():
			continue   # (it lies there yet)
		var at := t + (i + 1) * dt
		_k.goes_by = lerpf(_belt_from, _belt_till, float(i + 1) / (wait + more))
		_k.tell = func(loud: float, dust: Vector3) -> void: _then.append([at, loud, dust, _k.pos + _k.basis * (Vector3.UP * PropLib.height(_type) * 0.5) + dust])
		_k.step(dt)
	_k.tell = _nothing


static func _nothing(_loud: float, _dust: Vector3) -> void:
	pass


# How far from where they are is it? (from the middle line of their body, and its foot)
func _apart(s: Array) -> Vector3:
	var to: Vector3 = _k.shown().origin
	to.y = _k.foot()
	return s[1] - to


# How much higher does their foot stand than its by now, on a slope? (off that it comes down again: shoved.gd)
func _rises(s: Array) -> float:
	return clampf(_apart(s).y, maxf(_rise - RISES, 0.0), minf(_rise + RISES, Shoved.RISE_MAX) if _k.grounded else _rise)


# The same, a share of what may be (1: that is no shove that we know of).
func _off(s: Array) -> float:
	var by := _apart(s)
	by.y -= _rises(s)
	return maxf(by.length() / NEAR, (_k.shown().basis.get_rotation_quaternion() as Quaternion).angle_to(_turn(s[2], s[3])) / TURNED)


func _stand_in(from: Array, drops: bool) -> void:
	_free()
	_belt_from = -1.0
	_belt_till = -1.0
	var pose: Transform3D = from[3]
	var mid := Vector3.UP * PropLib.height(_type) * 0.5
	_k = Shoved.stand_in(_who, _type, from[1], from[2], pose.basis, (pose * mid - mid).y)
	_k.tell = _nothing
	_rise = 0.0
	_asides = 0
	if not drops:   # (on a slope it goes by the ground under its middle: shoved.gd)
		_rise = Shoved.risen(_k, from[1].y)


func _free() -> void:
	_astray = {}
	_bump = []
	if is_instance_valid(_k):
		_k.prop.free()
	_k = null


func _let_go() -> void:
	_free()
	_eye = {}
	_lay = false
	_missed = []
