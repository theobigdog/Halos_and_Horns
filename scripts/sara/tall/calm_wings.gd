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
#   under     ...beginning this far under it (0.5)
#   fold      how far elbow and wrist may close on a beat's way up
#   burst     seconds a beat of a jump or dash takes (then only one of them)
#   swing     how wide that beat is, times this;   drop   how much lower every beat is held (radians)
#   hz        beats a second in flight (else 2.2, a demon's 2.6); with `push` as well, both
#   push      in flight the body bobs up and down: the wings beat against that and nothing else, down as it rises, as if
#             they carried it (radians for a meter: 1.7 keeps the wrist where it is); hopping about, the same
#   open      how quickly the wings follow a change of pose (a second: 4 is soft);   close   ...shutting, within a second of a
#             jump: somebody who hops about does not have them open and shut all the time;   follow   ...and a beat (14)
#   rush      1: tells the wings' skin how fast they move ("rush" in its shader), see _soften (jointed wings, or a fairy's pairs)
#   ride      how much of the running body's rocking the wings ride out where they are fixed (0..1): they hang still
#             behind her instead of shaking with every step
#   stretch   seconds a stretch takes;    still   1: no quick shakes and flutters
#
# It also looks after what a wing's own meshes can bring: simpler versions for further away (lean_bag.gd; the jointed and
# folded copies wing_motion.gd makes have none), and a second, smaller pair (a node "Low" under each wing, tagged like it):
# that rides on the first's shoulder with joints of its own and folds away with it.
extends "res://scripts/wing_motion.gd"

const Base = preload("res://scripts/wing_motion.gd")
const Calm = preload("res://scripts/sara/tall/calm_wings.gd")   # (this file, for the class in it)
const OpenWings = preload("res://scripts/open_wings.gd")
const Fold = preload("res://scripts/wing_fold.gd")
const EASE := 0.05                 # how softly the lift runs into its limit (radians)

var limits := {}
var _second = null                 # the second pair, once jointed: [{side, sk, axes, shut, fold}]
var _dt := 0.0
var _was := ""
var _eased := PackedFloat32Array()  # the pose and the fold, following softly (`open`, `close`)
var _eased_fold := -1.0
var _easing := false                # (inside update(): others use the shoulder too, for poses of their own)
var _eased_now := false
var _age := 0.0                    # (just put on, crouching: they shut as quickly as anybody's)
var _push := 0.0
var _hop := 0.0                    # 1 in a jump or dash, wearing off over a second or two
var _rush := 0.0
var _rush_set := 0.0
var _lift_was := 0.0
var _soft := [0.0, 0.0]            # the trailing edges' flutter, smoothed: on the ground, in the air
var _slow := 0.0                   # where a beat of their own pace is (`hz`)
static var _thinned := {}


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
	var _second = null

	func update(delta: float, grounded: bool, own: bool, pos: Vector3) -> void:
		super(delta, grounded, own, pos)
		Calm.follow(self)

	func _shoulder(p: PackedFloat32Array) -> Basis:
		Calm.hold(p, limits)
		return super(p)


# The lift held under its limit (p is a wing's pose, changed in place).
static func hold(p: PackedFloat32Array, how: Dictionary) -> void:
	var cap: float = how.get("lift", INF)
	if cap < INF:
		var l := p[P_LIFT]
		var m := l - EASE * log(1.0 + exp((l - cap) / EASE))      # (the smooth smaller of the two)
		p[P_SWEEP] += float(how.get("back", 0.0)) * (l - m) + float(how.get("behind", 0.0)) * smoothstep(cap - float(how.get("under", 0.5)), cap, l)
		p[P_LIFT] = m


func _still() -> bool:
	return int(limits.get("still", 0)) == 1


func update(delta: float, grounded: bool, own: bool, pos: Vector3) -> void:
	_dt = delta
	_age += delta
	_easing = limits.has("open")
	_eased_now = false
	super(delta, grounded, own, pos)
	_ride(delta)
	follow(self)
	_easing = false
	if limits.has("rush"):
		_soften(delta)


# The wings' roots held back by the quick part of the body's sway where they are fixed: up and down and sideways, on
# the run only.
func _ride(delta: float) -> void:
	var k: float = limits.get("ride", 0.0)
	var skel: Skeleton3D = rig._sk
	if k <= 0.0 or skel == null:
		return
	_hop = 1.0 if _burst_t >= 0.0 or _air_w > 0.3 else move_toward(_hop, 0.0, delta * 0.7)
	var to_rig := (rig as Node3D).global_transform.affine_inverse() * skel.global_transform
	for e: Dictionary in _wings:
		var node: Node3D = e["node"]
		if not e.has("at0"):
			e["at0"] = node.position
			var up := node.get_parent() as Node3D
			var t := Transform3D.IDENTITY
			while up != null and not up is BoneAttachment3D:
				t = up.transform * t
				up = up.get_parent() as Node3D
			e["on"] = skel.find_bone((up as BoneAttachment3D).bone_name) if up != null else -1
			e["in_bone"] = t
		if int(e["on"]) < 0:
			continue
		var held := to_rig * skel.get_bone_global_pose(e["on"]) * (e["in_bone"] as Transform3D)
		var at := held * (e["at0"] as Vector3)
		var mean: Vector3 = e.get("hang", at)
		mean = mean.lerp(at, minf(1.0, delta * 2.0))
		e["hang"] = mean
		var off := mean - at
		var level: float = lerpf(e.get("level", at.y), at.y, minf(1.0, delta * lerpf(1.5, 0.6, _fly_w)))
		e["level"] = level
		_push = clampf(level - at.y, -0.12, 0.12) * float(limits.get("push", 0.0)) * maxf(_fly_w, smoothstep(0.0, 1.0, _hop) * (1.0 - _move_w) * (1.0 - _tuck_w))
		off = Vector3(off.x, off.y, 0.0).limit_length(0.08) * k * _move_w * (1.0 - _fly_w) * (1.0 - maxf(_eased_fold, 0.0))      # (shut, they lie on the back)
		node.position = (e["at0"] as Vector3) + held.basis.inverse() * off


# How fast the wings move just now, for a skin that softens its fine bright lines then: up in a moment, down slowly, so
# it holds through a whole flight and never pulses with the beat.
func _soften(delta: float) -> void:
	var sp := absf(_pose[P_LIFT] - _lift_was) / delta * 0.6
	_lift_was = _pose[P_LIFT]
	var want := maxf(smoothstep(0.1, 0.5, sp), maxf(_fly_w, 0.7 * _move_w)) * float(limits["rush"])
	_rush = lerpf(_rush, want, minf(1.0, delta * (9.0 if want > _rush else 0.9)))
	if absf(_rush - _rush_set) < 0.004:
		return
	_rush_set = _rush
	for e: Dictionary in _wings + (_second if _second != null else []):
		for at: Node in e["pair"]["nodes"] if e.has("pair") else [e.get("sk")]:
			var mi := at.get_node_or_null("Membrane") as MeshInstance3D if at != null else null
			if mi != null:
				mi.set_instance_shader_parameter("rush", _rush)


# The chest's turning ridden out the same way (wing_motion.gd's own does 0.8 of it).
func _calm_basis(delta: float, on_ground: bool) -> Basis:
	var base := super(delta, on_ground)
	var full: float = limits.get("ride", 0.0)
	if full <= 0.0 or _steady <= 0.001 or not _model_known:
		return base
	var q := (rig._sk as Skeleton3D).get_bone_global_pose(_chest).basis.get_rotation_quaternion() * _chest_rest.inverse()
	var k := Quaternion.IDENTITY.slerp(_chest_mean * q.inverse(), minf(_steady * lerpf(full / 0.8, 1.0, maxf(_eased_fold, 0.0)), 1.0))
	return _to_model * Basis(q.inverse() * k * q) * _to_model.inverse()


func _beats() -> int:
	return super() if not limits.has("burst") else 1


func _beat_time() -> float:
	return limits.get("burst", super())


# A slow stretch with no shake at its end, a settle without a rustle, no flutter on the run.
func _ground_pose(delta: float, speed: float) -> PackedFloat32Array:
	var p := super(delta, speed)
	if _event == "stretch" and _was != "stretch":
		_event_len = limits.get("stretch", _event_len)
	_was = _event
	if _still():
		for s in 2:
			_side_pose[s][P_TRAIL] = 0.0
		if _rustle > 0.0:
			_rustle = 0.09 * sin(PI * minf(_event_t / _event_len / 0.55, 1.0)) * (1.0 - _move_w)
		_soft[0] = lerpf(_soft[0], p[P_TRAIL], 1.0 - exp(-_dt * 2.5))
		p[P_TRAIL] = _soft[0]
	return p


func _glide_pose(vel: Vector3) -> PackedFloat32Array:
	var p := super(vel)
	if _still():
		_soft[1] = lerpf(_soft[1], p[P_TRAIL], 1.0 - exp(-_dt * 2.5))
		p[P_TRAIL] = _soft[1]
	return p


func _shoulder(p: PackedFloat32Array) -> Basis:
	if _easing:
		_ease()
		for i in NP:
			p[i] += _eased[i] - _pose[i]
		p[P_LIFT] += _push
	hold(p, limits)
	return super(p)


# The pose and the fold a softer step behind the real ones, once a frame.
func _ease() -> void:
	if _eased_now:
		return
	_eased_now = true
	if _eased_fold < 0.0 or _show_open():
		_eased = _pose.duplicate()
		_eased_fold = _fold
		return
	var beating := _burst_t >= 0.0 or _fly_w > 0.5
	var rate: float = lerpf(maxf(float(limits["open"]), 3.0), limits.get("close", 4.0), smoothstep(0.1, 0.5, _hop)) if _fold > _eased_fold else (float(limits.get("follow", 14.0)) if beating and _eased_fold < 0.02 else float(limits["open"]))
	if _age < 0.6 or _tuck_w > 0.3:
		rate = 12.0
	var k := 1.0 - exp(-_dt * rate)
	for i in NP:
		_eased[i] = lerpf(_eased[i], _pose[i], k)
	_eased_fold = lerpf(_eased_fold, _fold, k)


# A fairy's lower pair trails the shoulder as it really goes (softly), not the quick pose behind that.
func _remember(delta: float) -> void:
	super(delta)
	if _easing and _wings[0].has("pair"):
		_ease()
		_hist[_hist_at * 2] = _eased[P_LIFT]
		_hist[_hist_at * 2 + 1] = _eased[P_SWEEP]


func _shut_wings() -> void:
	if not _easing:
		super()
		return
	_ease()
	var real := _fold
	_fold = _eased_fold
	super()
	_fold = real


func _beat_pose(f: float, amp: float, bat: bool) -> PackedFloat32Array:
	if limits.has("hz") and _burst_t < 0.0:
		_slow = fposmod(_slow + _dt * float(limits["hz"]), 1.0)
		f = _slow
	var p := super(f, 0.0 if limits.has("push") and not limits.has("hz") and _burst_t < 0.0 else amp * float(limits.get("swing", 1.0)), bat)
	var fold: float = limits.get("fold", INF)
	p[P_LIFT] -= float(limits.get("drop", 0.0))
	p[P_ELBOW] = minf(p[P_ELBOW], fold)
	p[P_WRIST] = minf(p[P_WRIST], fold)
	return p


# ---------------- the second pair, and the simpler versions ----------------

# After each of the wings' own frames (wm: Calm or Title).
static func follow(wm) -> void:
	if not wm._jointed:
		return
	if wm._second == null:
		wm._second = _join(wm)
	if (wm._second as Array).is_empty():
		return
	var lag: Array = wm._lags()
	var shut: float = wm._eased_fold if wm.get("_easing") == true else wm._fold
	for e: Dictionary in wm._second:
		var side: float = e["side"]
		var p: PackedFloat32Array = wm._pose.duplicate()
		var extra: PackedFloat32Array = wm._side_pose[0 if side < 0.0 else 1]
		for i in NP:
			p[i] += extra[i]
		var b: Basis = wm._shoulder(p)
		_set_joints(e["sk"], side, wm._joint_quats(e["axes"], p, b, lag, true))
		if absf(shut - float(e["fold"])) > 0.001:
			e["fold"] = shut
			for mi: MeshInstance3D in e["shut"]:
				mi.set_blend_shape_value(0, shut if shut > 0.001 else 0.0)


static func _join(wm) -> Array:
	var out := []
	for w: Dictionary in wm._wings:
		if w.get("sk") != null:
			_thin(w["sk"])
		var low := (w["node"] as Node).get_node_or_null("Low") as Node3D
		if low == null:
			continue
		var side: float = w["side"]
		var sk := articulate(low, side)
		if sk == null:
			continue
		var shut: Array = wm._add_fold(low, sk, side) if wm._demon() else []
		_thin(sk)
		out.append({"side": side, "sk": sk, "axes": sk.get_meta("axes"), "shut": shut, "fold": -1.0})
	return out


# The simpler versions back on a jointed wing's meshes (index lists over the same points, so they fit any copy).
static func _thin(sk: Skeleton3D) -> void:
	for mi in sk.get_children():
		if not (mi is MeshInstance3D and mi.has_meta("lods")):
			continue
		var src: ArrayMesh = mi.mesh
		if not _thinned.has(src):
			var arr := src.surface_get_arrays(0)
			var m := ArrayMesh.new()
			var shapes := []
			if src.get_blend_shape_count() > 0:
				m.blend_shape_mode = src.blend_shape_mode
				m.add_blend_shape(src.get_blend_shape_name(0))
				shapes = src.surface_get_blend_shape_arrays(0)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes, mi.get_meta("lods"), Fold.custom_flags(src, 0, arr))
			_thinned[src] = m
		mi.mesh = _thinned[src]
