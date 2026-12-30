# Somebody disguised as a ball, as everybody else sees and hears them bounce (Dec 29; the law itself: bounce.gd).
#
# Word of where they are comes twenty times a second, and is drawn a tenth of a second later (remote_player.gd). In a straight line from one word to the
# next a ball that comes down fast turned round in the air, up to a hand's width over the floor, and a real one never does. So from one word to the
# next it goes here the way a ball goes: down on its arc, onto the floor there is, and up again by its share. Nothing is asked of anybody and
# nobody is told more than before: the words say at which step of the game they were true, where the floor is everybody can see, and how fast they went is
# worked out from that, step by step as their own game does it. Two ways that both fit (down on the floor in between, or not) are kept till the next word.
# Each touch found like that is a thud as well, as loud as the real one's (knock_heard.gd), and so is a wall they come off.
#
# Where they went otherwise (up into a jump, up a step), they are drawn as ever.
extends RefCounted

const Bounce = preload("res://scripts/bounce.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Knock = preload("res://scripts/knock.gd")

# All first guesses.
const OFF := 0.012           # m from where the ball would be by now, and it is that ball
const NEAR := 0.003          # m: and no other way there comes that much nearer to it
const LONGEST := 18          # steps without a word: nobody knows what it did meanwhile
const KEPT := 24             # ways
const TRIES := 24            # speeds it may have had, looked through for one that brings it there by way of the floor
const AGAIN := 0.07          # s: no ball is down twice within that (it was a step or two earlier or later than thought)
const LIES := 0.004          # m over the floor: it is down

var _who: Node3D             # remote_player.gd
var _type := ""
var _last := []              # the last word it has gone by
var _maybe := []             # how it may have gone from the word before to that one, the likeliest first: _run()
var _flat := Vector3.ZERO    # m/s it went along the floor then...
var _before := []            # ...and the word before that: [how fast, _rolls] (it may have come to the wall in the middle between two)
var _rolls := false          # ...and it did so as a ball does by itself: through the air, or slower and slower (who walks doesn't, and isn't heard at a wall)
var _ways := {}              # the moment a word was true -> [how high at each step from then on, at which of them it was down]
var _said := -INF            # when the last touch was
var thuds := []              # [[when, how hard, m/s], ...]


func _init(who: Node3D, type: String) -> void:
	_who = who
	_type = type


# All words of them there are, the oldest first.
func hears(snaps: Array) -> void:
	for s: Array in snaps:
		if _last.is_empty() or float(s[0]) > float(_last[0]) + 0.0001:
			_goes_to(s)
			_last = s


static func _steps_a_second() -> float:
	return float(Engine.physics_ticks_per_second)


func _goes_to(s: Array) -> void:
	if _last.is_empty():
		return
	var steps := roundi((float(s[0]) - float(_last[0])) * _steps_a_second())
	var from: Vector3 = _last[1]
	var to: Vector3 = s[1]
	var before := _maybe
	_maybe = []
	if steps < 1 or steps > LONGEST or float(s[4]) >= 0.0 or float(_last[4]) >= 0.0 or from.distance_to(to) > 40.0 * steps / _steps_a_second():
		_say(before)
		_flat = Vector3.ZERO
		return
	var went := Vector3(to.x - from.x, 0.0, to.z - from.z) * _steps_a_second() / steps
	var ground := _ground(from, to)
	for w: Dictionary in before:
		for longer: int in [0, 1]:   # (now and then somebody's own body takes a step more to come off the floor)
			var on := _run(from.y, w["v"], steps, ground, longer)
			if absf(on["y"] - to.y) < OFF:
				on["was"] = w
				_maybe.append(on)
				# (right on the floor at that very step, or just not yet: a hair decides, and the next word tells)
				if absf(to.y - ground[0]) < LIES and on["falls"] < -Bounce.LEAST:
					var other := on.duplicate(true)
					other["was"] = w
					if on["v"] < 0.0:
						other["v"] = Bounce.up_again(_type, -on["falls"] + ground[1]) + ground[1]
						other["downs"].append([steps, -on["falls"]])
					elif not on["downs"].is_empty() and on["downs"][-1][0] == steps:
						other["v"] = on["falls"]
						other["downs"].pop_back()
					_maybe.append(other)
				break
			if on["downs"].is_empty() and from.y - ground[0] >= LIES:
				break
	if not _maybe.is_empty():
		_only_the_near(to.y)
		_say([_maybe[0]["was"]])   # (now it is known which)
		_into_a_wall(from, went, steps)
	else:
		_say(before)
		_maybe = _found(from.y, to.y, steps, ground)
	_before = [_flat, _rolls] if _rolls else []
	var slower := (_flat.length() - went.length()) * _steps_a_second() / steps
	var up_there: bool = not _maybe.is_empty() and maxf(from.y, to.y) > ground[0] + LIES
	_rolls = up_there or _rolls and slower > Knock.ROLL_FRICTION * 0.5 and slower < Knock.ROLL_FRICTION * 2.0
	for w: Dictionary in _maybe:
		w.erase("was")
		w["at"] = float(_last[0])
	_flat = went
	if not _maybe.is_empty():
		var w: Dictionary = _maybe[0]
		_ways[_last[0]] = [w["ys"], w["downs"]]
		if _ways.size() > KEPT:
			_ways.erase(_ways.keys()[0])
		if _maybe.size() == 1:
			_say(_maybe)


# Of the ways that fit, only those that fit about as well as the best one, and each once.
func _only_the_near(y: float) -> void:
	var best := INF
	for w: Dictionary in _maybe:
		best = minf(best, absf(w["y"] - y))
	var near := []
	for w: Dictionary in _maybe:
		if absf(w["y"] - y) < best + NEAR and not near.any(func(o: Dictionary) -> bool: return absf(o["v"] - w["v"]) < 0.01 and is_same(o["was"], w["was"])):
			near.append(w)
	_maybe = near


# So it went: each time it was down on the way is heard, once.
func _say(maybe: Array) -> void:
	if maybe.is_empty():
		return
	for d: Array in maybe[0]["downs"]:
		var at: float = maybe[0]["at"] + d[0] / _steps_a_second()
		if d[1] > 0.0 and absf(at - _said) > AGAIN:
			thuds.append([at, d[1]])
			_said = at
		d[1] = -absf(d[1])


# From `y` at `v` m/s, step by step, as knock.gd has it: where it is then and how fast, how high at each step, and [at which it was down, how hard].
# `ground`: [how high the floor is, how fast a slope takes it down anyway]. `longer`: steps more that it lies on the floor, the first time.
func _run(y: float, v: float, steps: int, ground: Array, longer := 0) -> Dictionary:
	var delta := 1.0 / _steps_a_second()
	var ys := [y]
	var downs := []
	var lies := longer if y - ground[0] < LIES and v > 0.0 else 0
	var later := longer - lies
	var falls := v   # (how fast it came to the end of the last step, before the floor)
	for i in steps:
		if lies > 0:
			lies -= 1
			ys.append(y)
			continue
		var was := v
		v = Bounce.falls(_type, was, delta)
		var on := y + (was + v) * 0.5 * delta
		falls = v
		if on <= ground[0] and was <= 0.0 or on < ground[0] - LIES:
			var hits := Bounce.lands(_type, was, y - ground[0])
			var up := Bounce.up_again(_type, hits + ground[1])
			on = ground[0]
			v = ground[1] + up if up > 0.0 else 0.0
			if up > 0.0:
				downs.append([i + 1, hits])
				lies = later if downs.size() == 1 else 0
		y = on
		ys.append(y)
	return {"y": y, "v": v, "ys": ys, "downs": downs, "falls": falls}


# Nothing is known of how fast it went: which ways would bring it from `y` to `to` in that time?
func _found(y: float, to: float, steps: int, ground: Array) -> Array:
	var out := []
	var most := float(Bounce.of(_type)["most"])
	if y - ground[0] < LIES and absf(to - y) < LIES:
		return [_run(y, 0.0, steps, ground)]   # (it rolls, or lies there)
	# (through the air: the faster up, the higher)
	var secs := steps / _steps_a_second()
	var low := (to - y) / secs - 1.0
	var high := (to - y) / secs + Bounce.pull(_type) * secs + 1.0
	var free := _between(y, to, steps, [-INF, 0.0], low, high)
	if free["ys"].min() > ground[0] - LIES and absf(free["y"] - to) < OFF:
		out.append(free)
	# (or by way of the floor. From there it goes only up)
	if ground[0] > -INF:
		var last := {}
		for i in TRIES + 1:
			var v := -most * i / TRIES if y - ground[0] >= LIES else most * i / TRIES
			var w := _run(y, v, steps, ground)
			w["from"] = v
			if not w["downs"].is_empty() and not last.is_empty() and last["downs"].size() == w["downs"].size() and (last["y"] - to) * (w["y"] - to) <= 0.0:
				var fits := _between(y, to, steps, ground, last["from"], v)
				if absf(fits["y"] - to) < OFF and not out.any(func(o: Dictionary) -> bool: return absf(o["v"] - fits["v"]) < 0.05):
					out.append(fits)
			last = w
	return out


# ...one that is between those two speeds.
func _between(y: float, to: float, steps: int, ground: Array, a: float, b: float) -> Dictionary:
	var at_a: float = _run(y, a, steps, ground)["y"] - to
	var w := {}
	for i in 16:
		var mid := (a + b) * 0.5
		w = _run(y, mid, steps, ground)
		if (w["y"] - to) * at_a > 0.0:
			a = mid
		else:
			b = mid
	return w


# The floor under it, where it comes down: [how high (-INF: none near), how fast a slope takes it down].
func _ground(from: Vector3, to: Vector3) -> Array:
	var at := from.lerp(to, 0.5)
	var up := PropLib.height(_type) * 0.5
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, maxf(from.y, to.y) + up, at.z), Vector3(at.x, minf(from.y, to.y) - 1.6, at.z), 1, _not_them())
	var hit := _who.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["normal"].y < 0.5:
		return [-INF, 0.0]
	var n: Vector3 = hit["normal"]
	return [float(hit["position"].y), Bounce.along(_flat, n)]


func _not_them() -> Array[RID]:
	return [_who.get_rid()] if _who is CollisionObject3D else []


# It goes on as a ball does, but it has turned round, or lost most of its way: it has come off a wall, if there is one.
func _into_a_wall(from: Vector3, went: Vector3, steps: int) -> void:
	var was := _flat
	if not (_rolls and Bounce.hits_a_wall(was, went)):
		if _before.is_empty() or _flat.length() > _before[0].length() * 0.9 or not Bounce.hits_a_wall(_before[0], went):
			return
		was = _before[0]
	var fast := maxf(was.length(), _before[0].length() if not _before.is_empty() and _before[0].dot(was) > 0.0 else 0.0)   # (the word before may be half from before the wall, half from after)
	var up := Vector3.UP * PropLib.height(_type) * 0.5
	var q := PhysicsRayQueryParameters3D.create(from + up, from + up + was.normalized() * (PropLib.half_width(_type) + fast * steps / _steps_a_second() + 0.1), 1, _not_them())
	var hit := _who.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or absf(hit["normal"].y) > 0.5:
		return
	var till := clampf((from + up).distance_to(hit["position"]) - PropLib.half_width(_type), 0.0, fast * steps / _steps_a_second()) / fast
	thuds.append([float(_last[0]) + till, minf(fast / 6.0, 1.0) * 10.0])
	_flat = Vector3.ZERO
	_rolls = false


# How high it is `secs` s after that word (NAN: that isn't known; as ever then).
func high(word: Array, secs: float) -> float:
	var w: Array = _ways.get(word[0], [])
	return _on_the_way(w[0], w[1], secs) if not w.is_empty() else NAN


# No newer word yet: where will it be, `secs` s after the last? (NAN: that isn't known)
func ahead(secs: float) -> float:
	if _last.is_empty() or _maybe.is_empty():
		return NAN
	var at: Vector3 = _last[1]
	var steps := ceili(secs * _steps_a_second()) + 1
	var w := _run(at.y, _maybe[0]["v"], steps, _ground(at, at))
	return _on_the_way(w["ys"], w["downs"], secs)


# (a real ball is seen on the floor for as long as one step of the game lasts: so are they)
func _on_the_way(ys: Array, downs: Array, secs: float) -> float:
	var at := clampf(secs * _steps_a_second(), 0.0, ys.size() - 1.0)
	for d: Array in downs:
		if absf(at - d[0]) <= 0.5:
			return ys[d[0]]
	var i := mini(int(at), ys.size() - 2)
	return lerpf(ys[i], ys[i + 1], at - i)
