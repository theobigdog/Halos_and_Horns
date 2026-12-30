# Somebody disguised as a ball, as everybody else sees and hears them bounce (Dec 29; the law itself: bounce.gd).
#
# Word of where they are comes twenty times a second, and is drawn a tenth of a second later (remote_player.gd). In a straight line from one word to the
# next a ball that comes down fast turned round in the air, up to a hand's width over the floor, and a real one never does. So from one word to the
# next it goes here the way a ball goes: down on its arc, onto the floor there is, and up again by its share. Nothing is asked of anybody and
# nobody is told more than before: how fast it went is known from the words before, where the floor is everybody can see.
# Each touch found like that is a thud as well, as loud as the real one's (knock_heard.gd).
#
# Where they went otherwise (a jump, a wall, a step), they are drawn as ever.
extends RefCounted

const Bounce = preload("res://scripts/bounce.gd")

# All first guesses.
const OFF := 0.03            # m from where the ball would be by now, and it is that ball
const OFF_TIME := 0.01       # ...or s: some words come without the moment they were true (a decoy's)
const STEP := 1.0 / 60.0     # s: it may lie on the floor so long at a touch (the steps the game goes by)
const LONGEST := 0.3         # s without a word: nobody knows what it did meanwhile
const KEPT := 24             # ways

var _who: Node3D             # remote_player.gd
var _type := ""
var _last := []              # the last word it has gone by
var _v := NAN                # m/s it goes up then (NAN: not known)
var _floor := NAN            # where it touched last
var _ways := {}              # the moment a word was true -> [how high then, how fast, when it is down (INF: not before the next word), the floor there, when it is off again, how fast]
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


func _goes_to(s: Array) -> void:
	if _last.is_empty():
		return
	var secs := float(s[0]) - float(_last[0])
	var from: Vector3 = _last[1]
	var to: Vector3 = s[1]
	var knew := _v
	_v = NAN
	if secs > LONGEST or float(s[4]) >= 0.0 or float(_last[4]) >= 0.0 or from.distance_to(to) > 40.0 * secs:
		return
	var by := to.y - from.y
	if absf(by) < 0.002 and (is_nan(knew) or absf(knew) < Bounce.LEAST):
		_v = 0.0   # (it rolls, or lies there)
		return
	var g := Bounce.pull(_type)
	if not is_nan(knew):
		if absf(_high(knew, secs) - by) < OFF + absf(knew) * OFF_TIME:
			_keep(from.y, by / secs + g * secs * 0.5, INF, 0.0, 0.0, 0.0)
			_v = Bounce.falls(_type, knew, secs)
			_v += (by - _high(knew, secs)) / secs   # (as they are, not as they should be)
			return
		if _touches(from, to, knew, secs):
			return
	_v = by / secs - g * secs * 0.5


# How far up it gets in that time, let go at `v`.
func _high(v: float, secs: float) -> float:
	var most := float(Bounce.of(_type)["most"])
	var g := Bounce.pull(_type)
	var till := clampf((v + most) / g, 0.0, secs)   # (faster than that it doesn't fall)
	return v * till - g * till * till * 0.5 + (v if v < -most else -most) * (secs - till)


# Down on the floor on the way, and up again?
func _touches(from: Vector3, to: Vector3, v: float, secs: float) -> bool:
	var ground := _ground(from, to, v, secs)
	if is_nan(ground) or ground > from.y + 0.02:
		return false
	var drop := maxf(from.y - ground, 0.0)
	var g := Bounce.pull(_type)
	var hits := Bounce.lands(_type, v, drop)
	var down := maxf((v + hits) / g, 2.0 * drop / maxf(hits - v, 0.01))   # (at most as fast as it falls: the last of it at one speed)
	if down > secs + STEP:
		return false
	var up := Bounce.up_again(_type, hits)
	if up <= 0.0:
		if absf(to.y - ground) > OFF:
			return false
		_keep(from.y, v, minf(down, secs), ground, INF, 0.0)
		_v = 0.0
		return true
	# (when was it off again, to be where it is by now?)
	var rises := to.y - ground
	var root := up * up - 2.0 * g * rises
	if root < -2.0 * g * OFF:
		return false
	root = sqrt(maxf(root, 0.0))
	var best := INF
	for since: float in [(up - root) / g, (up + root) / g]:
		var lay := secs - since - down
		if absf(lay) < absf(best):
			best = lay
	if best < -STEP or best > STEP * 2.5:
		return false
	_keep(from.y, v, minf(down, secs), ground, minf(down, secs) + maxf(best, 0.0), up)
	_v = up - g * (secs - down - best)
	_floor = ground
	thuds.append([float(_last[0]) + minf(down, secs), hits])
	return true


# The floor under it, where it comes down.
func _ground(from: Vector3, to: Vector3, v: float, secs: float) -> float:
	var at := from.lerp(to, 0.5)
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, from.y + 0.15, at.z), Vector3(at.x, from.y + minf(_high(v, secs + STEP), 0.0) - 0.05, at.z), 1, _not_them())
	var hit := _who.get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit["position"].y) if not hit.is_empty() and hit["normal"].y > 0.5 else NAN


func _not_them() -> Array[RID]:
	return [_who.get_rid()] if _who is CollisionObject3D else []


func _keep(y: float, v: float, down: float, ground: float, off: float, up: float) -> void:
	_ways[_last[0]] = [y, v, down, ground, off, up]
	if _ways.size() > KEPT:
		_ways.erase(_ways.keys()[0])


# How high it is `secs` s after that word (NAN: that isn't known; as ever then).
func high(word: Array, secs: float) -> float:
	var w: Array = _ways.get(word[0], [])
	if w.is_empty():
		return NAN
	if secs < w[2]:
		return maxf(w[0] + _high(w[1], secs), w[3]) if w[2] < INF else w[0] + _high(w[1], secs)
	if secs < w[4]:
		return w[3]
	return w[3] + maxf(_high(w[5], secs - w[4]), 0.0)


# No newer word yet: where will it be, `secs` s after the last? (NAN: that isn't known)
func ahead(secs: float) -> float:
	if _last.is_empty() or is_nan(_v) or absf(_v) < 0.05 and is_nan(_floor):
		return NAN
	var at: Vector3 = _last[1]
	var to := _high(_v, secs)
	if to >= 0.0:
		return at.y + to
	var ground := _ground(at, at, _v, secs)
	if is_nan(ground) or at.y + to > ground:
		return at.y + to
	var drop := maxf(at.y - ground, 0.0)
	var hits := Bounce.lands(_type, _v, drop)
	var down := 2.0 * drop / maxf(hits - _v, 0.01)
	return ground + maxf(_high(Bounce.up_again(_type, hits), maxf(secs - down, 0.0)), 0.0)
