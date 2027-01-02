# Something loose is shoved, and on every screen it sets off at once: a real prop, and whoever looks like one (Dec 27).
#
# A real prop's shove is worked out by every screen for itself as the word of it comes. Somebody disguised is drawn as their own game says they
# went, which takes the way there and back and INTERP_DELAY on top, and longer on a busy PC. So everybody else's screen sets them off itself,
# by the very word that goes out for everything that gets a shove (main.gd _tell_shove), with the prop's own code (knock.gd) on a stand-in
# (shoved.gd), and draws that. Their own game does the same, so what comes from there goes the same way a moment later. Once it has
# caught up, they are drawn by it again. Where it goes another way (they walk off, or something was in their way there) it is theirs that counts.
#
# Only for what is seen here: nothing is sent, nobody is told more than before, and the host judges by what their game says, as ever. But what they run
# into on the host's own screen, a prop or a gate, goes from there at that moment, as from a real one: word of it from their game came too late for
# what everybody sees now (net_game.gd ran_into).
extends RefCounted

const Knock = preload("res://scripts/knock.gd")
const Shoved = preload("res://scripts/shoved.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Rides = preload("res://scripts/rides.gd")

# All first guesses.
const HERE := 0.1            # m from where the shove was given to the middle of whoever lies still...
const HERE_GOING := 0.4      # ...or goes with one already: it was for them (if nothing else is nearer)
const STILL := 0.004         # m, and radians x 5, from one word to the next: they lie still...
const STILL_FOR := 0.25      # s
const CAUGHT_UP := 0.02      # m from where we have them (and radians x 5): theirs has come to the same end
const STRAY := 0.3           # m from anywhere we had them: they went another way
const STRAY_FOR := 0.15      # ...for so many s (after a picture that took long the engine's steps are behind the clock for a moment, and we with them)
const WORD_IN := 0.5         # s: by then word of what the last shove did has come, over all but the slowest lines
const NEVER := 1.5           # s: by then we'd have heard that they stirred
const BACK := [0.12, 0.35]   # s it takes to go over to where they are, for no way at all and for a meter or more
const FLOOR := 0.08          # m under them at most: what hangs or falls isn't shoved off like that

var over := false            # they are drawn by their own game's word again
var making := false          # it is still what is seen: the thuds are its own

var _who: Node3D             # remote_player.gd
var _type := ""
var _k: Node
var _yaw := 0.0
var _rise := 0.0             # m their foot stands higher than its (a slope: shoved.gd)
var _been := []              # where its middle was, every step
var _since := 0.0            # s since the last shove
var _set_off := false        # their own game has them on the way
var _from: Transform3D       # how they lay
var _astray := 0.0           # s they have been somewhere else by now
var _back := -1.0            # going over to where they are: s so far (-1: not yet)
var _back_for := 0.0
var _last: Transform3D       # ...from there
var _voice: AudioStreamPlayer3D


# Are they lying still, as far as we have heard, on something that stays where it is?
static func lies_still(snaps: Array) -> bool:
	if snaps.size() < 2 or snaps[-1][4] >= 0.0:
		return false
	return _still_since(snaps) <= float(snaps[-1][0]) - minf(STILL_FOR, float(snaps[-1][0]) - float(snaps[0][0]))


# Since which moment (their clock) have they been where they are?
static func _still_since(snaps: Array) -> float:
	var end: Array = snaps[-1]
	var since: float = end[0]
	for i in range(snaps.size() - 2, -1, -1):
		var s: Array = snaps[i]
		if (s[1] as Vector3).distance_to(end[1]) > STILL or _turned(_look(s), _look(end)) > STILL * 5.0:
			break
		since = s[0]
	return since


static func _look(s: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, s[2]), s[1]) * (s[3] as Transform3D)


static func _turned(a: Transform3D, b: Transform3D) -> float:
	return a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion())


# `sm`: how they are drawn: [where, which way they face, how they lie].
func _init(who: Node3D, type: String, sm: Array) -> void:
	_who = who
	_type = type
	_yaw = sm[1]
	var pose: Transform3D = sm[2]
	_from = Transform3D(Basis(Vector3.UP, sm[1]), sm[0]) * pose
	var mid := Vector3.UP * PropLib.height(type) * 0.5
	_k = Shoved.stand_in(who, type, sm[0], sm[1], pose.basis, (pose * mid - mid).y)
	_k.tell = _says
	if who.snap and who.net != null:   # (the host's)
		_k.chain = func(other: Node, push: Vector3) -> void: who.net.ran_into(who, other, push)
		_k.gate = func(leaf: Node, at: Vector3) -> void: leaf.get_parent().leaned(at, false)
	if not PropLib.at_rest(type, _k.basis):
		_k.prop.set_meta("leans", true)   # (as the real one that was left so: knock.gd follow)
	_rise = Shoved.risen(_k, sm[0].y)
	_last = _from
	making = true


# Is there a floor right under it? (hanging on a wall, or in the air, they are on their own way)
func stands() -> bool:
	return _k.foot() - _k.floor_here() < FLOOR


func hit(push: Vector3) -> void:
	_since = 0.0
	_k.goes_by = Rides.host_now()
	var lay: bool = _k.fresh() or _k.resting
	_k.hit(push)
	if lay:
		_k.sets_off_with_it()


# What moves them here, as long as it does: a real prop is asked for its knock.gd just so (remote_player.gd goes_by_knock).
func knock() -> Node:
	return _k if making and is_instance_valid(_k) else null


# Where their prop stood by that as this step began (look_alikes.gd).
func stands_at() -> Transform3D:
	return Knock.LookAlikes.as_step_began(_k.prop).translated(Vector3.UP * _rise)


func since() -> float:
	return _since


# How far from there were they last seen, or are they by now?
func near(at: Vector3) -> float:
	var out: float = _k.shown().origin.distance_to(at)
	for p: Vector3 in _been:
		out = minf(out, p.distance_to(at))
	return out


func _says(loud: float, dust: Vector3) -> void:
	if _who._vanished or not making:
		return
	var mid: Vector3 = _k.pos + _k.basis * (Vector3.UP * PropLib.height(_type) * 0.5)
	if loud <= 0.0:
		Knock.dust(_who.get_tree(), mid + dust, _type)
		return
	if _voice == null:
		_voice = Knock.thud_voice()
		_who.add_child(_voice)
		_voice.top_level = true
	_voice.global_position = mid
	Knock.thud(_voice, _type, loud)


# With the engine's steps, as a real one goes.
func step(delta: float) -> void:
	if over or _back >= 0.0 or _k.waits:
		return
	_since += delta
	if not _k.resting:
		_k.goes_by = Rides.host_now()
		_k.step(delta)
		_been.append(_k.shown().origin)


# For every picture. `sm`: how they'd be drawn by what their game says. Gives how they are drawn instead.
func drawn(delta: float, sm: Array, snaps: Array) -> Array:
	var mid := Vector3.UP * PropLib.height(_type) * 0.5
	var theirs := Transform3D(Basis(Vector3.UP, sm[1]), sm[0]) * (sm[2] as Transform3D)
	if _back < 0.0:
		var xf: Transform3D = _k.shown().translated(Vector3.UP * _rise)
		var foot := Vector3(xf.origin.x, _k.foot() + _rise, xf.origin.z)
		var turn := Basis(Vector3.UP, _yaw)
		var pose := Transform3D(turn.inverse() * xf.basis, turn.inverse() * (xf.origin - foot))
		pose.origin -= pose.basis * mid
		_last = Transform3D(xf.basis, xf.origin)   # (about its middle)
		_astray = _astray + delta if near(theirs * mid) > STRAY else 0.0
		if not _goes_back(theirs, snaps):
			if _voice != null and _voice.playing:
				_voice.global_position = xf.origin
			return [foot, _yaw, pose]
		_back = 0.0
		_back_for = lerpf(BACK[0], BACK[1], minf(_last.origin.distance_to(theirs * mid), 1.0))
		making = false
		_k.prop.free()
		_k = null
	_back += delta
	var f := smoothstep(0.0, 1.0, _back / _back_for)
	if _back >= _back_for:
		over = true
		return sm
	var at := _last.origin.lerp(theirs * mid, f)
	if _voice != null and _voice.playing:
		_voice.global_position = at
	var lies := Basis(_last.basis.get_rotation_quaternion().slerp(theirs.basis.get_rotation_quaternion(), f))
	var turned := Basis(Vector3.UP, sm[1])
	var p := Transform3D(turned.inverse() * lies, turned.inverse() * (at - sm[0]))
	p.origin -= p.basis * mid
	return [sm[0], sm[1], p]


func _goes_back(theirs: Transform3D, snaps: Array) -> bool:
	var stirred: bool = theirs.origin.distance_to(_from.origin) > STILL * 2.0 or _turned(theirs, _from) > STILL * 10.0
	_set_off = _set_off or stirred
	if not _set_off:
		return _since > NEVER and float(snaps[-1][0]) - float(snaps[0][0]) > 0.0 and _who.heard_from() < STILL_FOR
	# (the last two words as well: still on their way as they come by there, they'd go on past it if the next word is lost)
	if _k.resting and snaps.size() > 1 and ([theirs, _look(snaps[-1]), _look(snaps[-2])] as Array).all(_at_the_end):
		return true
	if _astray > STRAY_FOR:
		return true
	# (theirs lies still by now, and is drawn so: that is where they are. Jan 2: but not while it is where we have them and only rocks a little less than
	# would be told: a real one rocks on to the end, and what fell against it waits for that)
	return not (_at_the_end(theirs) and not _k.resting) and _since > WORD_IN and lies_still(snaps) and _look(snaps[-1]).origin.distance_to(theirs.origin) < STILL


# Lying like that, are they where we have them?
func _at_the_end(lies: Transform3D) -> bool:
	return (lies * (Vector3.UP * PropLib.height(_type) * 0.5)).distance_to(_last.origin) < CAUGHT_UP and _turned(lies, _last) < CAUGHT_UP * 5.0


func end() -> void:
	making = false
	if _k != null and is_instance_valid(_k):
		_k.prop.queue_free()
	_k = null
	if is_instance_valid(_voice):
		_voice.finished.connect(_voice.queue_free)   # (what is heard is heard to its end)
		if not _voice.playing:
			_voice.queue_free()
	_voice = null
