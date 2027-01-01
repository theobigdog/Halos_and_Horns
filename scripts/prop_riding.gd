# An angel who stands on a prop rides it when it turns out to be a demon and sets off, flying too (Ted: "Angels need to be able to ride on demons when
# they are props. Including when the demon flies and whatnot").
#
# It tells nobody anything. As long as it stands still there is nothing to ride, it is as solid as the real one; and one that is being shoved about goes
# from under you, as a real one does (remote_player.gd _going). Only its own way is taken along. Decoys are ridden like the demons they look like.
#
# The rider's own game moves the rider: each step by as much as that body has moved on this screen since the last one, as far as no wall or ceiling is in
# the way. Scraped off, jumped off, or the demon changes back, drops out of sight or is suddenly somewhere else: the ride is over. On the host's own screen
# a body stands where its player last said, a good way ahead of what one sees (remote_player.gd snap), so there a stand-in only the rider feels is under
# them instead. Everybody is told what is ridden and where on it, and draws the rider on top of it, not where it was a moment ago. The demon's own game lets
# the rider through: nobody can be held down by somebody on their back (player.gd _pinned_by).
#
# The host (net_game.gd _rides_one) knows the way everybody went. Whoever says they ride a prop and is on top of where that one was within the last TRAIL
# seconds is where they may be, however high that is, and as fast as that one went or turned on top of their own legs (`went`); anywhere else the usual
# checks say no.
# First guesses, all the numbers.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")

const LAYER := 1 << 19          # the stand-in's: nothing else is on it or looks at it
const LOST_STEPS := 8           # steps without the floor (and no jump) that still count as riding
const JUMP := 3.0               # m in one step: it isn't going there, it is put there
const SCRAPED := 0.25           # m the way is short of where it went
const TRAIL := 1.5              # s
const SIDE := 0.6               # m past its edges...
const OVER := 0.7               # ...and over its top, that the host lets them be
const UNDER := 0.4

var on: Node3D = null           # what we ride
var at := Vector3.ZERO          # where on it, by its own heading
var _p: CharacterBody3D
var _lost := 0
var _stand: AnimatableBody3D = null


func _init(player: CharacterBody3D) -> void:
	_p = player


static func may_ride(who: CharacterBody3D) -> bool:
	return who.role == "angel" and who._pull_time <= 0.0 and who._shove == null and who._ladder.is_empty() and who._mantle_time <= 0.0


# (only somebody else's body, looking like a prop, going its own way)
static func ridable(n) -> bool:
	return is_instance_valid(n) and n is Node3D and n.get("eid") != null and n.has_method("drawn_now") and str(n.get("form")) != "" and n.get("_going") == null \
			and not n.get("_vanished")


# Before our step: as far as it went.
func before() -> void:
	if on == null:
		return
	if not ridable(on) or not may_ride(_p):
		off()
		return
	var seen: Transform3D = on.drawn_now()
	var by := seen * at - _p.global_position
	if by.length() > JUMP:
		off()
		return
	_put_stand(seen)
	if by.length() < 0.0005:
		return
	_p.add_collision_exception_with(on)
	if _stand != null:
		_p.add_collision_exception_with(_stand)
	var was := _p.global_position
	_p.move_and_collide(by, false, 0.001, true)
	if _stand != null:
		_p.remove_collision_exception_with(_stand)
	else:
		_p.remove_collision_exception_with(on)
	if (_p.global_position - was).distance_to(by) > SCRAPED:
		off()


# After it: what we stand on.
func after() -> void:
	if not may_ride(_p):
		off()
		return
	if _p.is_on_floor():
		for i in _p.get_slide_collision_count():
			var c := _p.get_slide_collision(i)
			if c.get_normal().y < 0.6:
				continue
			var under := c.get_collider()
			if under != null and (under == on or under == _stand):
				_lost = 0
				_sit()
				return
			if ridable(under):
				off()
				on = under
				_lost = 0
				_put_stand(on.drawn_now())
				_sit()
				return
			off()   # (something else)
			return
		if on != null:   # (standing still: the engine has nothing new to say of the floor)
			_sit()
		return
	if on == null:
		return
	_lost += 1
	if _p.velocity.y > 0.5 or _lost > LOST_STEPS:
		off()
	else:
		_sit()


func off() -> void:
	if on == null:
		return
	if is_instance_valid(on):
		if _stand != null:
			_p._pinned_by[on] = true   # (past it until we are clear of it)
	on = null
	if _stand != null:
		_stand.queue_free()
		_stand = null
		_p.collision_mask &= ~LAYER


# What the others are told: [its number, where on it], or null.
func said() -> Variant:
	return [int(on.eid), at.snappedf(0.01)] if on != null and is_instance_valid(on) else null


func _sit() -> void:
	at = on.drawn_now().affine_inverse() * _p.global_position


# (the host's own screen)
func _put_stand(seen: Transform3D) -> void:
	if not on.get("snap"):
		return
	if _stand == null:
		_stand = AnimatableBody3D.new()
		_stand.name = "RideStand"
		_stand.sync_to_physics = false
		_stand.collision_layer = LAYER
		_stand.collision_mask = 0
		_stand.add_child(CollisionShape3D.new())
		on.get_parent().add_child(_stand)
		_p.collision_mask |= LAYER
		_p.add_collision_exception_with(on)
	var cs: CollisionShape3D = _stand.get_child(0)
	cs.shape = on._shape.shape
	cs.transform = on._shape.transform
	_stand.global_transform = seen


# ---------- what the others do with it ----------

static func clean(v) -> Array:
	if not v is Array or (v as Array).size() != 2 or not v[0] is int or not v[1] is Vector3 or not (v[1] as Vector3).is_finite() or (v[1] as Vector3).length() > 12.0:
		return []
	return [v[0], v[1]]


# ---------- the host ----------

# Was something of this form, whose way this is ([[when, where, its heading], ...]: net_game.gd _record_history), just now where somebody at `pos` stood on top of it?
static func aboard(trail: Array, form: String, pos: Vector3, t: float) -> bool:
	if not PropLib.TYPES.has(form):
		return false
	var wide := PropLib.half_width(form) * 1.5 + SIDE   # (corner to corner)
	var tall := maxf(PropLib.height(form), PropLib.half_width(form) * 2.0) + OVER   # (however it lies)
	for i in range(trail.size() - 1, -1, -1):
		if t - float(trail[i][0]) > TRAIL and i < trail.size() - 1:
			break
		var d: Vector3 = pos - trail[i][1]
		if Vector2(d.x, d.z).length() < wide and d.y > -UNDER and d.y < tall:
			return true
	return false


# How far that one took whoever is on it since `from`: its way over the ground, and its turning (somebody at its edge swings round with it).
const PUT := 40.0               # m/s: faster than that it was put there, and nobody came along
static func went(trail: Array, form: String, from: float) -> float:
	var out := 0.0
	var wide := PropLib.half_width(form) * 1.5 + SIDE
	for i in range(trail.size() - 1, 0, -1):
		if float(trail[i][0]) <= from:
			break
		var by: Vector3 = trail[i][1] - trail[i - 1][1]
		var step := Vector2(by.x, by.z).length()
		if step <= maxf(PUT * (float(trail[i][0]) - float(trail[i - 1][0])), SIDE):
			out += step
		if trail[i].size() > 2 and trail[i - 1].size() > 2:
			out += absf(wrapf(float(trail[i][2]) - float(trail[i - 1][2]), -PI, PI)) * wide
	return out
