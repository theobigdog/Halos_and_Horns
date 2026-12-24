# The angel on the title screen spreads her wings (Dec 23, in place of the arms-up "Cheer"): a deep breath, the palms
# open low at her sides, the wings spread wide, held, and folded again. title_stage.gd plays it when the demon is found.
# Only a body it is asked for ever has it, and only the title asks: nothing here can play in a round.
#
#   OpenWings.prepare(body)      each frame until it says true: works the motion out for this body, a sliver a frame
#                                (all at once it would hold a frame up), then gives it to the body
#   OpenWings.play(body, rate)   plays it once (false, and nothing happens, if it isn't ready)
#
# THE BODY. The motion is worked out from the body's own Idle: it starts and ends in the very pose she stands in, the idle
# breathes on under it, the feet stay where they are (the legs are solved to them, a long gown's shortened swing
# included), and a woman's narrower shoulders or a classic's short arms come along. It hangs in an animation library of
# its own on that one body (the main library is shared by every body in the game). The library's name starts with "Idle"
# on purpose: the skins that hold something (a staff, a book, a harp, an orb) keep holding it through any animation
# called that, and would let go for another.
# THE WINGS. wing_motion.gd moves them as always; Wings below is that same code plus one more pose, mixed in by where the
# motion is. It takes over a body's wings as they are, mid-breath. (Kept out of wing_motion.gd: every winged skin loads
# that, so any edit there makes all their built pieces and Wardrobe pictures stale.)
extends RefCounted

const Mine = preload("res://scripts/open_wings.gd")   # (this file, for the two classes in it)
const LIBRARY := "Idle_Title"
const CLIP := LIBRARY + "/Open_Wings"
const BLEND := 0.3                 # seconds into it, from wherever the idle's breath is: she only stands meanwhile
const LENGTH := BLEND + 4.4        # seconds
const FPS := 30.0
const SLIVER := 500                # microseconds of working out a frame (at least one step)

# The motion: channels of [seconds after BLEND, values]. A smooth curve goes through the values and never past them, and
# the channels start and stop at different moments, so nothing moves in lock-step.
#   HIPS         [x, y, z, yaw, pitch, roll]  (model units and degrees, added to the idle's)
#   SPINE .. HEAD   [pitch (+ forward), yaw (+ to her left), roll]
#   ARM_L, ARM_R    how far each arm has gone to LOW_OUT
#   WINGS        how far the wings are spread
const HIPS := [[0.0, [0, 0, 0, 0, 0, 0]], [1.2, [0, 0.006, 0.02, 0, -2, 0]], [2.7, [0, 0.006, 0.02, 0, -2, 0]], [4.0, [0, 0, 0, 0, 0, 0]]]
const SPINE := [[0.0, [0, 0, 0]], [0.4, [2, 0, 0]], [1.3, [-4, 0, 0]], [2.7, [-4, 0, 0]], [3.9, [0, 0, 0]]]
const CHEST := [[0.0, [0, 0, 0]], [0.4, [2.5, 0, 0]], [1.4, [-7, 0, 0]], [2.75, [-7, 0, 0]], [4.0, [0, 0, 0]]]
const HEAD := [[0.0, [0, 0, 0]], [0.45, [9, 0, 0]], [1.45, [-3, 0, 0]], [2.1, [-2, 8, 0]], [2.8, [0, 8, 0]], [3.9, [0, 0, 0]]]
const ARM_R := [[0.0, [0]], [0.2, [0]], [1.45, [1]], [2.7, [1]], [4.05, [0]]]
const ARM_L := [[0.0, [0]], [0.28, [0]], [1.55, [1]], [2.75, [1]], [4.15, [0]]]
const WINGS := [[0.0, [0]], [0.3, [0]], [1.55, [1]], [2.7, [1]], [4.0, [0]]]
# The open arm, in the chest's frame, for the left one (x is out from the body, and mirrored for the right): the wrist
# from the chest bone, and which way the elbow points, the fingers point and the palm faces.
const LOW_OUT := {"wrist": Vector3(0.56, -0.40, 0.14), "elbow": Vector3(0.4, -0.2, -0.9), "fingers": Vector3(0.62, -0.72, 0.3),
		"palm": Vector3(-0.25, 0.2, 0.95)}
const HOLDING := 0.25              # a body that holds something leans this much of it: a staff's foot swings with the chest
const REACH := 0.94                # the open arm's wrist is at most this share of the arm's length from the shoulder

static var _made := {}             # kind of body -> the library with its motion
static var _making := {}           # kind of body -> the Maker still at it


# Works the motion out for this body, a sliver a call, and gives it to the body. True once it is there.
static func prepare(body: Node3D) -> bool:
	var ap := _player(body)
	if ap == null:
		return false
	if ap.has_animation_library(LIBRARY):
		return true
	var sk: Skeleton3D = body.get("_sk")
	if sk == null or not ap.has_animation("Idle"):
		return false
	var key := _kind(ap, sk)
	if not _made.has(key):
		if not _making.has(key):
			var m := Maker.new(ap.get_animation("Idle"), sk)
			if m.fits:
				_making[key] = m
			else:
				_made[key] = null   # (not this kind of skeleton: she just goes on standing)
			return false
		var maker: Maker = _making[key]
		var from := Time.get_ticks_usec()
		while not maker.done():
			maker.step(sk)
			if Time.get_ticks_usec() - from > SLIVER:
				return false
		_making.erase(key)
		var lib := AnimationLibrary.new()
		lib.add_animation(CLIP.get_slice("/", 1), maker.finish())
		_made[key] = lib
		return false
	if _made[key] == null:
		return false
	ap.add_animation_library(LIBRARY, _made[key])
	Wings.take_over(body)
	return true


# Plays it once, `rate` times as fast. False (and nothing happens) if this body hasn't got it.
static func play(body: Node3D, rate := 1.0) -> bool:
	var ap := _player(body)
	if ap == null or not ap.has_animation(CLIP):
		return false
	body.set("_playing", CLIP)
	ap.speed_scale = 1.0
	ap.play(CLIP, BLEND, rate)
	# (then the rig goes back to its idle. Wings below sees to it once it has been played, whatever the clock says: the
	# title may stop halfway, behind another menu)
	body.set("_action_until", Time.get_ticks_msec() / 1000.0 + LENGTH / rate)
	return true


static func _player(body: Node3D) -> AnimationPlayer:
	return body.get("anim") if is_instance_valid(body) and "anim" in body and "_action_until" in body else null


# Bodies that share this share the motion: the same idle on the same bones.
static func _kind(ap: AnimationPlayer, sk: Skeleton3D) -> String:
	var at := ""
	for b in ["hips", "chest", "head", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "lowerleg.l", "foot.l"]:
		at += str(sk.get_bone_rest(maxi(sk.find_bone(b), 0)).origin)
	return "%d %s %s %s" % [ap.get_animation("Idle").get_instance_id(), at, _gown(sk), _holds(sk)]


# Do this body's hands hold something through every kind of idle (a staff, a book, a harp, an orb)?
static func _holds(sk: Skeleton3D) -> bool:
	return sk.get_children().any(func(m): return m is SkeletonModifier3D and m.get_script() != null and m.get_script().get_script_constant_map().has("HOLDS"))


# How much of the legs' swing a long gown leaves (scripts/tall/gown_modifier.gd: bone -> share). {} without one.
static func _gown(sk: Skeleton3D) -> Dictionary:
	for m in sk.get_children():
		if m is SkeletonModifier3D and m.get("keep") is Dictionary:
			return m.get("keep")
	return {}


# ================================================================ the wings

class Wings extends "res://scripts/wing_motion.gd":
	const FOLD_BACK := 1.2             # seconds to fold them if the motion is cut short
	var spread := 0.0                  # 0 as always .. 1 wide

	# In the place of the wings' motion a body has now, going on from exactly where that is.
	static func take_over(body: Node3D) -> void:
		var old = body.get("_wm")
		if old == null or old is Wings or (old.get("_wings") as Array).is_empty():
			return
		var w := Wings.new(body, null)
		for p in old.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				w.set(p["name"], old.get(p["name"]))
		body.set("_wm", w)

	func _ground_pose(delta: float, speed: float) -> PackedFloat32Array:
		var ap: AnimationPlayer = rig.anim
		if ap.current_animation == CLIP:
			spread = Mine.curve(WINGS, ap.current_animation_position - BLEND)[0]
			_event_in = maxf(_event_in, 1.5)   # (no fidget of their own on top)
			rig._action_until = Time.get_ticks_msec() / 1000.0 + 1.0
		else:
			if rig._playing == CLIP:   # (played: back to the idle in this same frame, which starts in the pose this ends in)
				rig._action_until = 0.0
			spread = move_toward(spread, 0.0, delta / FOLD_BACK)
		var p := super(delta, speed)
		if spread <= 0.0:
			return p
		for s in 2:   # (a stretch they were in the middle of gives way)
			_side_pose[s] = _mix(_side_pose[s], _zero(), spread)
		return _mix(p, _pose_of(0.06, 0.34 + 0.02 * sin(_t * TAU / 4.2), 0.2, -0.16, -0.5, 0.08, 0.04), spread)


# ================================================================ working it out

class Maker extends RefCounted:
	const MOVED := ["hips", "spine", "chest", "head", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "upperarm.r", "lowerarm.r", "wrist.r",
			"hand.r", "upperleg.l", "lowerleg.l", "foot.l", "upperleg.r", "lowerleg.r", "foot.r"]

	var fits := true               # does this skeleton have the bones?
	var _idle: Animation
	var _names := PackedStringArray()
	var _parents := PackedInt32Array()
	var _rot := {}                 # bone -> its rotation track in the idle
	var _pos := {}
	var _gown := {}
	var _lean := 1.0
	var _steps := int(round(LENGTH * FPS))
	var _at := 0                   # the next step
	var _pace := 1.0               # the idle this many times faster, so a whole number of its breaths fits
	var _turns := {}               # bone -> its rotation at every step
	var _hips := []                # ...and where the hips are

	func _init(idle: Animation, sk: Skeleton3D) -> void:
		_idle = idle
		_gown = Mine._gown(sk)
		_lean = HOLDING if Mine._holds(sk) else 1.0
		for i in sk.get_bone_count():
			_names.append(sk.get_bone_name(i))
			_parents.append(sk.get_bone_parent(i))
		for t in idle.get_track_count():
			if idle.track_get_key_count(t) == 0:
				continue
			var bone := str(idle.track_get_path(t)).get_slice(":", 1)
			if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				_rot[bone] = t
			elif idle.track_get_type(t) == Animation.TYPE_POSITION_3D:
				_pos[bone] = t
		for b in MOVED:
			fits = fits and b in _names
			_turns[b] = []
		fits = fits and _rot.has("hips") and idle.length > 0.0
		if fits:
			_pace = maxf(1.0, roundf(LENGTH / idle.length)) * idle.length / LENGTH

	func done() -> bool:
		return _at > _steps

	func _time(s: int) -> float:
		return LENGTH * s / float(_steps)

	func _idle_time(s: int) -> float:
		return fposmod(_time(s) * _pace, _idle.length)

	func step(sk: Skeleton3D) -> void:
		_solve(sk, _time(_at) - BLEND, _idle_time(_at))
		_at += 1

	func finish() -> Animation:
		var a := Animation.new()
		a.length = LENGTH
		var base := str(_idle.track_get_path(_rot["hips"])).get_slice(":", 0)
		for bone in _rot:   # (what the motion leaves alone goes on breathing with the idle)
			if not _turns.has(bone):
				_copy(a, _rot[bone])
		for bone in _pos:
			if bone != "hips":
				_copy(a, _pos[bone])
		for bone in _turns:
			var n := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(n, NodePath(base + ":" + bone))
			for s in _steps + 1:
				a.rotation_track_insert_key(n, _time(s), _turns[bone][s])
		var h := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(h, NodePath(base + ":hips"))
		for s in _steps + 1:
			a.position_track_insert_key(h, _time(s), _hips[s])
		return a

	func _copy(a: Animation, t: int) -> void:
		var n := a.add_track(_idle.track_get_type(t))
		a.track_set_path(n, _idle.track_get_path(t))
		var still := _idle.track_get_key_count(t) == 1
		for s in ([0] if still else range(_steps + 1)):
			if _idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(n, _time(s), _idle.rotation_track_interpolate(t, _idle_time(s)))
			else:
				a.position_track_insert_key(n, _time(s), _idle.position_track_interpolate(t, _idle_time(s)))

	func _solve(sk: Skeleton3D, time: float, it: float) -> void:
		# the idle's own pose, in each bone's parent and in model space
		var loc := {}
		var was := {}
		for i in _names.size():
			var n := _names[i]
			var r := sk.get_bone_rest(i)
			var b := Basis(_idle.rotation_track_interpolate(_rot[n], it)) if _rot.has(n) else r.basis
			var o := _idle.position_track_interpolate(_pos[n], it) if _pos.has(n) else r.origin
			if _gown.has(n):   # (as the gown will have it: that is where the feet are seen)
				b = Basis(_swung(r.basis, b, _gown[n]))
			loc[n] = Transform3D(b, o)
			was[n] = (was[_names[_parents[i]]] if _parents[i] >= 0 else Transform3D()) * loc[n]
		var now := {}
		# the trunk
		var h := Mine.curve(HIPS, time)
		var hips: Transform3D = was["hips"]
		now["hips"] = Transform3D(_turn(h[4] * _lean, h[3], h[5]) * hips.basis, hips.origin + Vector3(h[0], h[1], h[2]))
		var on := sk.get_bone_parent(sk.find_bone("hips"))
		var hl: Transform3D = (was[_names[on]] as Transform3D).affine_inverse() * now["hips"] if on >= 0 else now["hips"]
		_turns["hips"].append(hl.basis.get_rotation_quaternion())
		_hips.append(hl.origin)
		var up := "hips"
		for e in [["spine", SPINE], ["chest", CHEST], ["head", HEAD]]:
			var n: String = e[0]
			var v := Mine.curve(e[1], time)
			var extra := _turn(v[0] * (_lean if n != "head" else 1.0), v[1], -v[2])
			var parent: Transform3D = now[up]
			var g := parent * (loc[n] as Transform3D)
			if n == "head":   # (the head's own turn is about the body's upright, not the bent neck)
				g.basis = extra * g.basis
			else:
				g.basis = parent.basis * extra * parent.basis.inverse() * g.basis
				up = n
			now[n] = g
			_turns[n].append((parent.basis.inverse() * g.basis).get_rotation_quaternion())
		_arm("l", 1.0, Mine.curve(ARM_L, time)[0], loc, was, now["chest"])
		_arm("r", -1.0, Mine.curve(ARM_R, time)[0], loc, was, now["chest"])
		_leg("l", loc, was, now["hips"])
		_leg("r", loc, was, now["hips"])
		for n: String in _gown:   # (and what to ask for, for the gown to leave that)
			if _turns.has(n) and _gown[n] > 0.0:
				_turns[n][-1] = _swung(sk.get_bone_rest(sk.find_bone(n)).basis, Basis(_turns[n][-1] as Quaternion), 1.0 / _gown[n])

	func _arm(side: String, m: float, w: float, loc: Dictionary, was: Dictionary, chest: Transform3D) -> void:
		var ua: Transform3D = loc["upperarm." + side]
		var la: Transform3D = loc["lowerarm." + side]
		var wr: Transform3D = loc["wrist." + side]
		var ha: Transform3D = loc["hand." + side]
		if w <= 0.0001:
			for n in ["upperarm.", "lowerarm.", "wrist.", "hand."]:
				_turns[n + side].append((loc[n + side] as Transform3D).basis.get_rotation_quaternion())
			return
		var mirror := Vector3(m, 1.0, 1.0)
		var shoulder := chest * ua.origin
		# the idle's wrist, carried by the moved chest: the hand's path is a straight blend from there, so it glides
		var carry: Transform3D = chest * (was["chest"] as Transform3D).affine_inverse()
		var idle_wrist: Vector3 = carry * (was["wrist." + side] as Transform3D).origin
		var idle_elbow: Vector3 = carry * (was["lowerarm." + side] as Transform3D).origin
		# (a classic's arms don't reach that far: as far as they go with the elbow still a little bent, or it would snap straight)
		var there := shoulder + (chest * ((LOW_OUT["wrist"] as Vector3) * mirror) - shoulder).limit_length((la.origin.length() + wr.origin.length()) * REACH)
		var to := idle_wrist.lerp(there, w)
		var idle_pole := idle_elbow - (shoulder + idle_wrist) * 0.5
		var pole := idle_pole.normalized().lerp(chest.basis * ((LOW_OUT["elbow"] as Vector3) * mirror).normalized(), w)
		var elbow := _joint(shoulder, to, la.origin.length(), wr.origin.length(), pole)
		var gu := _aim(carry.basis * (was["upperarm." + side] as Transform3D).basis, elbow - shoulder)
		var gf := _aim(gu * la.basis, to - elbow)
		var fingers: Vector3 = (chest.basis * ((LOW_OUT["fingers"] as Vector3) * mirror)).normalized()
		var palm: Vector3 = (chest.basis * ((LOW_OUT["palm"] as Vector3) * mirror)).normalized()
		var back := -(palm - fingers * palm.dot(fingers)).normalized()
		var open := Basis(fingers.cross(back).normalized(), fingers, back)
		var gh := Basis((gf * wr.basis * ha.basis).get_rotation_quaternion().slerp(open.get_rotation_quaternion(), w))
		# the forearm takes half of the hand's twist (about its own length, +Y), so the wrist doesn't wring. (By w: taken at
		# once, the forearm snapped round at the start and the end)
		var rel := gf.inverse() * gh
		gf = gf * Basis(Vector3.UP, clampf(atan2(rel.z.x, rel.z.z), -1.9, 1.9) * 0.5 * w)
		var gw := Basis((gf * wr.basis).get_rotation_quaternion().slerp((gh * ha.basis.inverse()).get_rotation_quaternion(), 0.55 * w))
		_turns["upperarm." + side].append((chest.basis.inverse() * gu).get_rotation_quaternion())
		_turns["lowerarm." + side].append((gu.inverse() * gf).get_rotation_quaternion())
		_turns["wrist." + side].append((gf.inverse() * gw).get_rotation_quaternion())
		_turns["hand." + side].append((gw.inverse() * gh).get_rotation_quaternion())

	# Both feet stay exactly where the idle has them.
	func _leg(side: String, loc: Dictionary, was: Dictionary, hips: Transform3D) -> void:
		var ul: Transform3D = loc["upperleg." + side]
		var ll: Transform3D = loc["lowerleg." + side]
		var foot: Transform3D = was["foot." + side]
		var hip := hips * ul.origin
		var pole: Vector3 = (was["lowerleg." + side] as Transform3D).origin - ((was["upperleg." + side] as Transform3D).origin + foot.origin) * 0.5
		if pole.length() < 0.02:
			pole = Vector3(0, 0, 1)
		var knee := _joint(hip, foot.origin, ll.origin.length(), (loc["foot." + side] as Transform3D).origin.length(), pole)
		var gu := _aim(hips.basis * ul.basis, knee - hip)
		var gl := _aim(gu * ll.basis, foot.origin - knee)
		_turns["upperleg." + side].append((hips.basis.inverse() * gu).get_rotation_quaternion())
		_turns["lowerleg." + side].append((gu.inverse() * gl).get_rotation_quaternion())
		_turns["foot." + side].append((gl.inverse() * foot.basis).get_rotation_quaternion())

	# A bone's turn from its rest, made `k` times as far.
	static func _swung(rest: Basis, b: Basis, k: float) -> Quaternion:
		var r := rest.get_rotation_quaternion()
		var q := (r.inverse() * b.get_rotation_quaternion()).normalized()
		var v := Vector3(q.x, q.y, q.z) * (1.0 if q.w >= 0.0 else -1.0)
		var l := v.length()
		return r * Quaternion(v / l, 2.0 * atan2(l, absf(q.w)) * k) if l > 0.00001 else r

	static func _turn(pitch: float, yaw: float, roll: float) -> Basis:
		return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll))

	# Two bones from a to b, bending toward `pole`: where the joint between them goes.
	static func _joint(a: Vector3, b: Vector3, la: float, lb: float, pole: Vector3) -> Vector3:
		var d := b - a
		var dist := clampf(d.length(), absf(la - lb) + 0.005, (la + lb) * 0.9995)
		var dir := d.normalized()
		var c := clampf((la * la + dist * dist - lb * lb) / (2.0 * la * dist), -1.0, 1.0)
		var perp := pole - dir * pole.dot(dir)
		perp = perp.normalized() if perp.length() > 0.0001 else dir.cross(Vector3.RIGHT).normalized()
		return a + dir * la * c + perp * la * sqrt(maxf(0.0, 1.0 - c * c))

	# A basis turned the shortest way so its +Y (a bone's length) points along `dir`.
	static func _aim(b: Basis, dir: Vector3) -> Basis:
		var from := b.y.normalized()
		var to := dir.normalized()
		if from.dot(to) > 0.99999:
			return b.orthonormalized()
		return Basis(Quaternion(from, to)) * b.orthonormalized()


# A smooth curve through [time, [values]] that never goes past a key (Fritsch and Carlson's monotone cubic).
static func curve(keys: Array, t: float) -> Array:
	var n := keys.size()
	if t <= keys[0][0]:
		return keys[0][1]
	if t >= keys[n - 1][0]:
		return keys[n - 1][1]
	var i := 0
	while t >= keys[i + 1][0]:
		i += 1
	var out := []
	var dt: float = keys[i + 1][0] - keys[i][0]
	var s: float = (t - keys[i][0]) / dt
	var s2 := s * s
	var s3 := s2 * s
	for c in (keys[0][1] as Array).size():
		out.append((2.0 * s3 - 3.0 * s2 + 1.0) * keys[i][1][c] + (s3 - 2.0 * s2 + s) * _slope(keys, i, c) * dt
				+ (-2.0 * s3 + 3.0 * s2) * keys[i + 1][1][c] + (s3 - s2) * _slope(keys, i + 1, c) * dt)
	return out


static func _slope(keys: Array, i: int, c: int) -> float:
	if i == 0 or i == keys.size() - 1:
		return 0.0
	var h0: float = keys[i][0] - keys[i - 1][0]
	var h1: float = keys[i + 1][0] - keys[i][0]
	var d0: float = (float(keys[i][1][c]) - float(keys[i - 1][1][c])) / h0
	var d1: float = (float(keys[i + 1][1][c]) - float(keys[i][1][c])) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)
