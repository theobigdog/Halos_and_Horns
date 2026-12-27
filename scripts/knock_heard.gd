# What everybody else hears and sees as somebody disguised as a loose prop comes down, runs into something or goes over (Dec 26: a real prop
# thuds and raises dust on every screen, somebody who looks like one did so on their own alone).
#
# Nobody sends a thud. Every screen works it out for itself, as it does for a real prop: the prop's own code (knock.gd) goes along unseen
# with what is drawn (remote_player.gd), one word of where they are after the other, and says when and how hard it lands.
# Word of them comes a tenth of a second before it is drawn, so each stretch is known, and has been compared with where they really went,
# by the time it is seen: only a stretch that the prop would have gone just so is heard. Whoever walks, jumps or flies by themselves
# goes otherwise and makes no thud, as ever.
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

var _who: Node3D            # remote_player.gd
var _type := ""
var _k: Node = null         # the prop that goes along
var _was := []              # the last word of them it has gone by
var _lay := false           # they lay still till then
var _rise := 0.0            # m their foot stands higher than its (a slope: shoved.gd)
const RISES := 0.08         # ...and by how much that changes from one word to the next, at most
var _belt_from := -1.0      # the belts' clock, over the stretch in hand (-1: they are on none)
var _belt_till := -1.0
var _asides := 0
var _aside := false
var _pushes := []           # [[a shove, till when (our clock)], ...]: not seen yet
var _missed := []           # they set off, and nothing says why: from there, and what came since
var _tips := {}             # ...it may be this (_how_it_tips)
var _asked := false
var _then := []             # [[when it is to be heard, how loud (0: that is dust), where the dust rises, from its middle, and where that is], ...]
var _voice: AudioStreamPlayer3D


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


# They set off, and only now it is known why: over all that once more.
func _over_again() -> void:
	if _missed.is_empty():
		return
	var again := _missed
	_missed = []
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


# Another picture: they are drawn as they were at `now` (by their clock), `mid` is the middle of that.
func drawn(snaps: Array, now: float, mid: Vector3) -> void:
	_pushes = _pushes.filter(func(p: Array) -> bool: return p[1] > _who._here())
	for s: Array in snaps:
		if _was.is_empty() or s[0] > _was[0] + 0.0001:
			_on_to(s.duplicate())
	while not _then.is_empty() and now >= _then[0][0]:
		var e: Array = _then.pop_front()
		if _who._vanished:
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


func end() -> void:
	_let_go()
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
	if _k != null:
		if not _goes_on(from[0], s, steps):
			_let_go()
		return
	var at := _carried(from, s)
	if _gap(at[0], _turn(at[1], from[3]), s) < 1.0:
		_lay = true
	elif _lay:
		_lay = false
		from[1] = at[0]
		from[2] = at[1]
		_sets_off(from, s, steps)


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
		_free()
	_tips = {}
	# (tipping off something starts as slowly as falling straight: which of the two it is shows by how it would tip)
	var tips: bool = holds and not _asked and (how.is_empty() or how[0] == Vector3.ZERO)
	if how.is_empty() or tips:
		_missed = [from, s]
		if tips:
			_how_it_tips(from)
		return
	_stand_in(from, not how[0] is Vector3 or how[0] == Vector3.ZERO)
	_go(from[0], steps - how[1], how[0], how[1])
	_k.rode_at = s[4]
	_seen(how[0])
	_still_at_it(s)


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
		return _still_at_it(s)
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
		_go(t, how[1], how[0], steps - how[1])
		_seen(how[0])
		return _still_at_it(s)
	_go(t, 0, null, steps)
	var flat := _apart(s) * Vector3(1, 0, 1)
	_k.set_aside(flat, float(steps) / Engine.physics_ticks_per_second)
	_asides += 1
	_aside = true
	if flat.length() < ASIDE and _asides <= ASIDES and _off(s) < 1.0:
		return _still_at_it(s)
	_then.resize(mini(_then.size(), tells))
	return false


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
	if is_instance_valid(_k):
		_k.prop.free()
	_k = null


func _let_go() -> void:
	_free()
	_lay = false
	_missed = []
