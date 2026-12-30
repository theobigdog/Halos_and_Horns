# The motion of the owner-only pair's wings: wing_motion.gd as it is, held in where their new halo and horns stand, with
# slower beats and nothing quick in it (glowing skin that shakes flickers). open_wings.gd does the same for the title
# screen: a copy that takes a body's wings over as they are. (Kept out of wing_motion.gd: every winged skin loads that, so
# any edit there makes all their built pieces and Wardrobe pictures stale. Nobody else's wings move any differently.)
#
#   Calm.keep(wings, limits)     from a skin's wings(): a small node under them gives this motion to whoever wears them
#
# limits (all may be left out):
#   lift      the shoulder's lift eases off under this (radians)
#   back      ...and what is cut off sweeps back instead, times this
#   behind    the wing sweeps back by this much more as it nears that lift, so a raised wing stands behind the head
#   fold      how far elbow and wrist may close on a beat's way up
#   hz        beats a second in flight;   burst   seconds a beat of a jump or dash takes
#   stretch   seconds a stretch takes;    still   1: no quick shakes and flutters
extends "res://scripts/wing_motion.gd"

const Base = preload("res://scripts/wing_motion.gd")
const Calm = preload("res://scripts/sara/tall/calm_wings.gd")   # (this file, for the class in it)
const OpenWings = preload("res://scripts/open_wings.gd")
const EASE := 0.05                 # how softly the lift runs into its limit (radians)

var limits := {}


static func keep(wings: Node3D, how: Dictionary) -> void:
	var k := Keeper.new()
	k.name = "Calm"
	k.limits = how
	wings.add_child(k)


# In the place of the wings' motion a body has now, going on from exactly where that is.
static func take_over(body: Node, how: Dictionary) -> void:
	var old = body.get("_wm")
	var w = Title.new(body, null) if old is OpenWings.Wings else Calm.new(body, null)
	for p in old.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			w.set(p["name"], old.get(p["name"]))
	w.limits = how
	body.set("_wm", w)


# Watches the body it is worn by: a body given new wings, or put together again, starts with the ordinary motion.
class Keeper extends Node:
	var limits := {}
	var _rig: Node = null

	func _enter_tree() -> void:
		_rig = get_parent()
		while _rig != null and not "_wm" in _rig:
			_rig = _rig.get_parent()
		set_process(_rig != null)

	func _process(_delta: float) -> void:
		var wm = _rig.get("_wm")
		if wm != null and wm.get_script() in [Base, OpenWings.Wings] and not (wm.get("_wings") as Array).is_empty():
			Calm.take_over(_rig, limits)


# ...and the title screen's, which has a pose of its own (open_wings.gd).
class Title extends "res://scripts/open_wings.gd".Wings:
	var limits := {}

	func _shoulder(p: PackedFloat32Array) -> Basis:
		Calm.hold(p, limits)
		return super(p)


# The lift held under its limit (p is a wing's pose, changed in place).
static func hold(p: PackedFloat32Array, how: Dictionary) -> void:
	var cap: float = how.get("lift", INF)
	if cap < INF:
		var l := p[P_LIFT]
		var m := l - EASE * log(1.0 + exp((l - cap) / EASE))      # (the smooth smaller of the two)
		p[P_SWEEP] += float(how.get("back", 0.0)) * (l - m) + float(how.get("behind", 0.0)) * smoothstep(cap - 0.5, cap, l)
		p[P_LIFT] = m


func _still() -> bool:
	return limits.get("still", 0) == 1


func _shoulder(p: PackedFloat32Array) -> Basis:
	hold(p, limits)
	return super(p)


func _beat_pose(f: float, amp: float, bat: bool) -> PackedFloat32Array:
	var p := super(f, amp, bat)
	var fold: float = limits.get("fold", INF)
	p[P_ELBOW] = minf(p[P_ELBOW], fold)
	p[P_WRIST] = minf(p[P_WRIST], fold)
	return p
