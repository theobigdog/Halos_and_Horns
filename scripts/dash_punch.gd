# The Flying Dash's punch (Ted, Dec 7: "Please add an animation of a solid punch to occur during the peak of the
# dash"). The KayKit punches are a boxer's jab thrown standing, out to the side on the tall body's long arms, and the
# dash cut them off before they landed. This is one committed straight punch thrown in flight: the fist cocked back at
# the ribs with the shoulders turned away, then driven straight out along the dash with the right shoulder behind it,
# the body leaning into it and the legs trailing, the other fist pulled back to the chest; held a moment, then back
# into the flying pose (Jump_Idle), so the rig's fade into flying or landing starts from where it ends.
#
#   DashPunch.add(player)   adds "Dash_Punch" to the player's library (made once per library, from its own Jump_Idle,
#                           so the tall body's longer rests and a woman's narrower shoulders come with it)
#   DashPunch.Lean          a skeleton modifier (character_rig.gd adds it) that turns the whole body toward the way the
#                           dash goes (up, down, sideways), so the fist always drives along the dash
#
# The punch lands STRIKE seconds in at speed 1: the middle of the 0.4 s burst. character_rig.dash_punch() plays it
# faster or slower for a shorter or longer burst.
extends RefCounted

const NAME := "Dash_Punch"
const SOURCE := "Jump_Idle"
const STRIKE := 0.2              # seconds in: the fist fully out
const LENGTH := 0.72             # ...and back in the flying pose
const FPS := 40.0

# The key poses. lean: the body tipped forward (degrees); turn: [hips, spine, chest] turned about the body's length
# (+ brings the right shoulder forward); head: its own nod back (degrees) so the eyes stay on where it's going.
# Arms: [frame, upper arm, forearm] directions (+X her left, +Y up, +Z ahead); "c" the chest's frame, "w" the dash's
# (straight ahead, whatever the body does). Legs: [thigh, shin, foot] in the hips' frame.
const CHAMBER := {
	"lean": 18.0, "turn": [-12.0, -24.0, -38.0], "head": 14.0,
	"arm.r": ["c", Vector3(-0.3, -0.38, -0.88), Vector3(0.12, 0.12, 0.98)],    # elbow back, fist cocked at the ribs
	"arm.l": ["c", Vector3(0.22, -0.82, 0.48), Vector3(-0.62, 0.3, 0.72)],     # the other fist across the chest, guarding
	"leg.r": [Vector3(0.0, -0.9, 0.42), Vector3(0.0, -0.8, -0.6), Vector3(0.0, -0.6, -0.8)],   # gathered under
	"leg.l": [Vector3(0.04, -0.95, 0.3), Vector3(0.0, -0.85, -0.53), Vector3(0.0, -0.55, -0.83)],
}
const STRUCK := {
	"lean": 42.0, "turn": [14.0, 30.0, 46.0], "head": 36.0,
	"arm.r": ["w", Vector3(0.12, 0.02, 1.0), Vector3(0.12, 0.02, 1.0)],         # dead straight along the dash
	"arm.l": ["c", Vector3(0.3, -0.62, -0.72), Vector3(-0.15, 0.3, 0.94)],     # pulled back hard, fist at the chest
	"leg.r": [Vector3(-0.03, -0.75, -0.66), Vector3(0.0, -0.6, -0.8), Vector3(0.0, -0.35, -0.94)],  # trailing straight
	"leg.l": [Vector3(0.05, -0.85, 0.52), Vector3(0.0, -0.75, -0.66), Vector3(0.0, -0.45, -0.89)],   # knee driven up
}
const FOLLOW := {
	"lean": 44.0, "turn": [16.0, 33.0, 50.0], "head": 38.0,
	"arm.r": ["w", Vector3(0.14, 0.0, 1.0), Vector3(0.14, 0.0, 1.0)],
	"arm.l": ["c", Vector3(0.3, -0.64, -0.7), Vector3(-0.15, 0.3, 0.94)],
	"leg.r": [Vector3(-0.03, -0.72, -0.69), Vector3(0.0, -0.58, -0.82), Vector3(0.0, -0.35, -0.94)],
	"leg.l": [Vector3(0.05, -0.86, 0.5), Vector3(0.0, -0.75, -0.66), Vector3(0.0, -0.45, -0.89)],
}
# [time, pose (or "" for the flying pose), how much of the pose (from the flying pose), easing into it]
const KEYS := [
	[0.0, "chamber", 0.6, "out"],
	[0.08, "chamber", 1.0, "out"],      # (a short wind-up)
	[STRIKE, "struck", 1.0, "in"],      # (accelerating: the fist snaps out)
	[0.34, "follow", 1.0, "line"],
	[LENGTH, "", 0.0, "both"],
]

# Fists (the rigs have no finger bones: the hands are one piece from the wrist out). The hand bone folds down under
# the knuckles by FIST_CURL (the fingers tuck under the palm, the knuckle ridge leads) and Lean squashes it to
# FIST_SCALE, so it reads as a block, not a blade. Palms face down at rest (KayKit's and the tall hands alike):
# a straight punch's horizontal fist.
const FIST_CURL := 82.0
const FIST_SCALE := Vector3(1.08, 0.58, 1.18)   # (the hand bone's own axes: y runs out along the fingers)
const PALM := Vector3.DOWN
const HANDS := {"arm.r": ["wrist.r", "hand.r"], "arm.l": ["wrist.l", "hand.l"]}
const ARMS := {"arm.r": ["upperarm.r", "lowerarm.r"], "arm.l": ["upperarm.l", "lowerarm.l"]}
const LEGS := {"leg.r": ["upperleg.r", "lowerleg.r", "foot.r"], "leg.l": ["upperleg.l", "lowerleg.l", "foot.l"]}

static var _made := {}            # source animation id -> the punch made from it


static func add(ap: AnimationPlayer) -> void:
	if ap == null or not ap.has_animation(SOURCE):
		return
	var lib := ap.get_animation_library("")
	if lib == null:
		return
	var src := ap.get_animation(SOURCE)
	var key := src.get_instance_id()
	var sk_found := ap.get_parent().find_children("*", "Skeleton3D", true, false) if ap.get_parent() else []
	if sk_found.is_empty():
		return
	if not _made.has(key):
		_made[key] = make(src, sk_found[0])
	# (the tall rig copies every animation of the KayKit library into its own, turning the arms in: a copy of
	# another library's punch is replaced by this library's own)
	if lib.has_animation(NAME):
		if lib.get_animation(NAME) == _made[key]:
			return
		lib.remove_animation(NAME)
	lib.add_animation(NAME, _made[key])


# The punch for a skeleton whose flying pose is `src` (its first frame).
static func make(src: Animation, sk: Skeleton3D) -> Animation:
	var fly := {}   # bone -> its flying rotation (local)
	var tracks := {}
	for t in src.get_track_count():
		var bone := str(src.track_get_path(t)).get_slice(":", 1)
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D and src.track_get_key_count(t) > 0:
			fly[bone] = src.track_get_key_value(t, 0)
		tracks[t] = bone
	var poses := {"chamber": _pose(sk, CHAMBER, fly), "struck": _pose(sk, STRUCK, fly), "follow": _pose(sk, FOLLOW, fly)}
	var a := Animation.new()
	a.length = LENGTH
	a.loop_mode = Animation.LOOP_NONE
	for t in src.get_track_count():
		var type := src.track_get_type(t)
		if src.track_get_key_count(t) == 0:
			continue
		var bone: String = tracks[t]
		var n := a.add_track(type)
		a.track_set_path(n, src.track_get_path(t))
		a.track_set_interpolation_type(n, Animation.INTERPOLATION_LINEAR)
		if type != Animation.TYPE_ROTATION_3D or not poses["struck"].has(bone):
			# everything the punch doesn't move holds the flying pose
			a.track_insert_key(n, 0.0, src.track_get_key_value(t, 0))
			continue
		var steps := int(ceil(LENGTH * FPS))
		for i in steps + 1:
			var time := minf(i / FPS, LENGTH)
			a.track_insert_key(n, time, _at(time, bone, poses, fly))
	return a


# A bone's rotation `time` seconds in: between the key poses either side, eased.
static func _at(time: float, bone: String, poses: Dictionary, fly: Dictionary) -> Quaternion:
	var prev: Array = KEYS[0]
	for i in range(1, KEYS.size()):
		var k: Array = KEYS[i]
		if time <= k[0] or i == KEYS.size() - 1:
			var x := clampf((time - prev[0]) / maxf(k[0] - prev[0], 0.001), 0.0, 1.0)
			match k[3]:
				"in": x = x * x * x
				"out": x = 1.0 - pow(1.0 - x, 2.0)
				"both": x = x * x * (3.0 - 2.0 * x)
			return _key(prev, bone, poses, fly).slerp(_key(k, bone, poses, fly), x).normalized()
		prev = k
	return _key(prev, bone, poses, fly)


static func _key(k: Array, bone: String, poses: Dictionary, fly: Dictionary) -> Quaternion:
	var f: Quaternion = fly.get(bone, Quaternion.IDENTITY)
	if k[1] == "":
		return f
	return f.slerp(poses[k[1]][bone], k[2]).normalized()


# A pose's local rotations (bone -> Quaternion), worked out in skeleton space from the rest pose.
static func _pose(sk: Skeleton3D, spec: Dictionary, fly: Dictionary) -> Dictionary:
	var want := {}   # bone -> its rotation in skeleton space
	var rest := {}
	for i in sk.get_bone_count():
		rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var lean := Quaternion(Vector3.RIGHT, deg_to_rad(spec["lean"]))   # (+ tips the top toward +Z, ahead)
	var turn: Array = spec["turn"]
	var w := {}
	for i in 3:
		w[["hips", "spine", "chest"][i]] = lean * Quaternion(Vector3.UP, deg_to_rad(turn[i]))
	for b in w:
		want[b] = w[b] * rest[b]
	# the head: back up level-ish, facing ahead again
	want["head"] = lean * Quaternion(Vector3.RIGHT, -deg_to_rad(spec["head"])) * Quaternion(Vector3.UP, -deg_to_rad(turn[2]) * 0.8) * rest["head"]
	for arm in ARMS:
		var s: Array = spec[arm]
		var frame: Quaternion = Quaternion.IDENTITY if s[0] == "w" else w["chest"]
		var bones: Array = ARMS[arm]
		for j in 2:
			want[bones[j]] = _aim(rest[bones[j]], frame * (s[j + 1] as Vector3).normalized())
		# the wrist straight on, the hand folded into a fist
		var turned: Quaternion = want[bones[1]] * (rest[bones[1]] as Quaternion).inverse()
		var hb: Array = HANDS[arm]
		want[hb[0]] = turned * rest[hb[0]]
		var straight: Quaternion = turned * rest[hb[1]]
		var axis := (straight * Vector3.UP).cross(turned * PALM)
		want[hb[1]] = Quaternion(axis.normalized(), deg_to_rad(FIST_CURL)) * straight if axis.length() > 0.001 else straight
	for leg in LEGS:
		var s: Array = spec[leg]
		var bones: Array = LEGS[leg]
		for j in 3:
			want[bones[j]] = _aim(rest[bones[j]], w["hips"] * (s[j] as Vector3).normalized())
	# down the tree: every bone not aimed keeps its flying turn under its (now posed) parent
	var g := {}
	var out := {}
	for i in sk.get_bone_count():
		var name := sk.get_bone_name(i)
		var p := sk.get_bone_parent(i)
		var pg: Quaternion = g[sk.get_bone_name(p)] if p >= 0 else Quaternion.IDENTITY
		if want.has(name):
			g[name] = want[name]
			out[name] = (pg.inverse() * want[name]).normalized()
		else:
			g[name] = pg * (fly.get(name, sk.get_bone_rest(i).basis.get_rotation_quaternion()) as Quaternion)
	return out


# The rest rotation turned the shortest way so the bone (its +Y) points along `dir` (skeleton space).
static func _aim(rest_q: Quaternion, dir: Vector3) -> Quaternion:
	var from := (rest_q * Vector3.UP).normalized()
	var to := dir.normalized()
	var axis := from.cross(to)
	var d := clampf(from.dot(to), -1.0, 1.0)
	if axis.length() < 0.0001:
		return rest_q if d > 0.0 else Quaternion(Vector3.FORWARD, PI) * rest_q
	return Quaternion(axis.normalized(), acos(d)) * rest_q


# Turns the whole body toward the way the dash goes, by `amount` (character_rig.gd eases it in and out with the
# punch): `aim` is the turn from straight ahead (skeleton space), about the hips. And squashes the hands into fists by
# `fist` (a modifier, so nothing is left scaled when the punch is cut short).
class Lean extends SkeletonModifier3D:
	var amount := 0.0
	var aim := Quaternion.IDENTITY
	var fist := 0.0                # 0..1: the hands squashed into fists (FIST_SCALE)
	var _hips := -1
	var _hands := []

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if fist > 0.001:
			if _hands.is_empty():
				for h in ["hand.r", "hand.l"]:
					if sk.find_bone(h) >= 0:
						_hands.append(sk.find_bone(h))
			var k := Vector3.ONE.lerp(FIST_SCALE, fist)
			for h in _hands:
				sk.set_bone_pose_scale(h, sk.get_bone_pose_scale(h) * k)
		if amount <= 0.001:
			return
		if _hips < 0:
			_hips = sk.find_bone("hips")
			if _hips < 0:
				return
		var parent := sk.get_bone_parent(_hips)
		var pq := Quaternion.IDENTITY
		while parent >= 0:
			pq = sk.get_bone_pose_rotation(parent) * pq
			parent = sk.get_bone_parent(parent)
		var turn := pq.inverse() * Quaternion.IDENTITY.slerp(aim, amount) * pq
		sk.set_bone_pose_rotation(_hips, (turn * sk.get_bone_pose_rotation(_hips)).normalized())
