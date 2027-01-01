# A crouch for sneaking (Ted, Nov 20; the KayKit packs have no crouch animation): after the normal
# animation poses the skeleton each frame, this sinks the hips, leans the body forward and bends the legs
# to suit, by `amount` (0 standing .. 1 fully crouched). character_rig.gd eases it in and out.
#
# THE FEET stay where the animation has them (Dec 26: the knees used to be bent by fixed angles, which held every
# crouching foot 4 to 13 cm over the floor, and a sneaking one up to 20 cm over it and 11 cm in it): the hips sink and each
# leg is solved from its hip to its foot, thigh and shin. The lower foot stands on the floor.
#
# THE DUCK: under something low (`room`, from character_rig.gd: how high the hair and the crown may come) the body goes
# down further, into a squat with its back bent, as far as it takes and no further (`duck`, 0 .. 1). In a skirt it kneels:
# the cloth goes only about halfway with the thighs, and a squat's came out through the front of every gown. (So there a
# thigh never goes as far forward as that body's own crouch takes it, ducked or not: `bends`.)
extends SkeletonModifier3D

var amount := 0.0
var head_scale := 1.0           # demons' heads a bit bigger, so they read at a distance (Ted, Nov 21)
var hip_drop := HIP_DROP        # (TallRig.crouch sets these two for the tall body)
var bend := 1.0                 # share of BENDS' angles
var bends: Dictionary = BENDS   # (a tall body may bring its own: a gown's crouch is a sinking curtsey)

var room := INF                 # the most the head and crown may reach over the floor (skeleton units; INF: the open)
var duck := 0.0                 # how far down it went for that
# how high they reach (skeleton units), as last posed: with no duck, and all the way down (known once `room` has been set)
var tall := 0.0
var least := 0.0
var front := 0.0                # ...and how far ahead of the feet the head is

# bone -> [local axis, degrees at a full crouch]
const BENDS := {
	"upperleg.l": [Vector3.RIGHT, -62.0], "upperleg.r": [Vector3.RIGHT, -62.0],
	"lowerleg.l": [Vector3.RIGHT, 95.0], "lowerleg.r": [Vector3.RIGHT, 95.0],
	"foot.l": [Vector3.RIGHT, -35.0], "foot.r": [Vector3.RIGHT, -35.0],
	"spine": [Vector3.RIGHT, 18.0], "chest": [Vector3.RIGHT, 10.0],
	"head": [Vector3.RIGHT, -20.0],
}
const HIP_DROP := 0.18          # KayKit units the hips sink at a full crouch
# (shares of the leg's length) how far the hips go back over the heels, crouched; and all the way down: how far they sink
# and go back
const BACK := 0.07
# In the open a crouch goes this share of the way down too (Ted: "make the crouching a little more extreme/obvious"; until then nothing of it). First guess.
const OPEN := 0.38
const DUCK_DROP := 0.66
const DUCK_BACK := 0.2
# ...and how far each part of the back bends then, the head up again to look ahead (degrees)
const DUCK_LEAN := {"hips": 24.0, "spine": 24.0, "chest": 14.0, "head": -46.0}
const KNEEL_LEAN := {"hips": 0.0, "spine": 38.0, "chest": 24.0, "head": -46.0}
const SKIRT := 0.7              # (that share of its own bends' thigh: at all of it a knee just showed)
const TRUNK := ["hips", "spine", "chest", "head"]
const STRETCH := 0.9999         # the most of its length a leg is stretched to

# Looked up once a skeleton, not every frame (`bends` is set before this node goes on one: TallRig.crouch):
var _for: Skeleton3D
var _head := -1
var _trunk := []                # [bone, degrees forward at a full crouch] for each of TRUNK
var _over := []                 # the bones over the hips, the root first
var _legs := []                 # [thigh, shin, foot, toes, heel and ball (in the foot's space), toe tip (in the toes')]
var _leg := 1.0                 # a leg's length
var _kneels := false            # in a skirt (those bodies bring their own `bends`)
var _thigh := 0.0               # ...and how far forward its crouch takes a thigh (rad)
var _marks := PackedVector3Array()   # the top of the hair and the crown, in the head bone's space


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if sk != _for:
		_know(sk)
	if head_scale != 1.0 and _head >= 0:
		sk.set_bone_pose_scale(_head, Vector3.ONE * head_scale)
	duck = OPEN * amount
	if (amount <= 0.001 and room == INF) or _trunk.is_empty():
		return
	var over := Transform3D.IDENTITY
	for b: int in _over:
		over = over * sk.get_bone_pose(b)
	var poses := _trunk.map(func(t: Array) -> Transform3D: return sk.get_bone_pose(t[0]))
	if room < INF:
		if _marks.is_empty():
			_marks = marks(sk, _head)
		duck = _duck_for(over, poses)
	# the legs as the animation has them, and the lower sole
	var hips := over * (poses[0] as Transform3D)
	var at := []
	var sole := INF
	for l: Array in _legs:
		var thigh := hips * sk.get_bone_pose(l[0])
		var shin := thigh * sk.get_bone_pose(l[1])
		var foot := shin * sk.get_bone_pose(l[2])
		at.append([thigh, shin, foot])
		sole = minf(sole, _sole(sk, l, foot, 0.0))
	# the trunk
	var done := _bent(over, poses, duck)
	var up := over
	for i in _trunk.size():
		var g: Transform3D = done[i]
		var local := up.affine_inverse() * g
		sk.set_bone_pose_rotation(_trunk[i][0], local.basis.get_rotation_quaternion())
		if i == 0:
			sk.set_bone_pose_position(_trunk[0][0], local.origin)
		up = g
	# the legs, from the hips to those feet
	hips = done[0]
	front = (done[-1] as Transform3D).origin.z
	for i in _legs.size():
		var foot: Transform3D = at[i][2]
		foot.origin.y -= sole * amount
		_step(sk, _legs[i], hips, at[i][0], at[i][1], foot)


# One leg from the hips down to `foot`: thigh and shin turned in the knee's own plane, the foot held as it was.
func _step(sk: Skeleton3D, l: Array, hips: Transform3D, thigh0: Transform3D, shin0: Transform3D, foot: Transform3D) -> void:
	var from := hips * sk.get_bone_pose_position(l[0])
	var a := thigh0.origin.distance_to(shin0.origin)
	var foot0 := shin0 * sk.get_bone_pose_position(l[2])
	var b := shin0.origin.distance_to(foot0)
	var way := foot.origin - from
	var far := clampf(way.length(), absf(a - b) * 1.01 + 0.0001, (a + b) * STRETCH)
	way = way.normalized()
	# (the knee goes the way the foot points)
	var ahead := foot.basis * (l[5] - l[4] as Vector3)
	var out := (ahead - way * ahead.dot(way)).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var knee := from + (way * c + out * sqrt(1.0 - c * c)) * a
	var ankle := from + way * far
	var toes := 0.0
	if _kneels:
		var d := knee - from
		var d0 := shin0.origin - thigh0.origin
		var past := atan2(d.z, -d.y) - _thigh * amount - maxf(atan2(d0.z, -d0.y), 0.0)
		if past > 0.0:
			# the knee down in front of it, the shin back along the floor, the foot up on its toes
			knee = from + d.rotated(Vector3.RIGHT, past)
			toes = clampf((past - 0.1) * 1.8, 0.0, 1.2)
			var was := _sole(sk, l, foot, 0.0)
			foot.basis = Basis(Vector3.RIGHT, toes) * foot.basis
			var x := foot.origin.x - knee.x
			var y := foot.origin.y + was - _sole(sk, l, foot, toes) - knee.y
			var z := sqrt(maxf(b * b - x * x - y * y, 0.0))
			ankle = knee + Vector3(x, y, lerpf(z if ankle.z > knee.z else -z, -z, smoothstep(0.0, 0.2, past))).normalized() * b
	var q_hips := hips.basis.get_rotation_quaternion()
	var q_thigh := Quaternion((shin0.origin - thigh0.origin).normalized(), (knee - from).normalized()) * thigh0.basis.get_rotation_quaternion()
	var q_shin := Quaternion((foot0 - shin0.origin).normalized(), (ankle - knee).normalized()) * shin0.basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(l[0], q_hips.inverse() * q_thigh)
	sk.set_bone_pose_rotation(l[1], q_thigh.inverse() * q_shin)
	sk.set_bone_pose_rotation(l[2], q_shin.inverse() * foot.basis.get_rotation_quaternion())
	if toes > 0.0:
		sk.set_bone_pose_rotation(l[3], sk.get_bone_pose_rotation(l[3]) * Quaternion(Vector3.RIGHT, -toes))


# How high the sole of a foot is at its lowest (heel, ball, the tip of the toes), the toes curled up by `curl`.
static func _sole(sk: Skeleton3D, l: Array, foot: Transform3D, curl: float) -> float:
	var toes := foot * sk.get_bone_pose(l[3]) * Transform3D(Basis(Vector3.RIGHT, -curl), Vector3.ZERO)
	return minf(minf((foot * (l[4] as Vector3)).y, (foot * (l[5] as Vector3)).y), (toes * (l[6] as Vector3)).y)


# The hips, spine, chest and head (skeleton space) crouched `amount` and ducked `d`.
func _bent(over: Transform3D, poses: Array, d: float) -> Array:
	var out := []
	var up := over
	var lean := KNEEL_LEAN if _kneels else DUCK_LEAN
	for i in _trunk.size():
		var p: Transform3D = poses[i]
		var t: Transform3D = up * p
		var turn: float = _trunk[i][1] * amount * bend + lean[TRUNK[i]] * d
		if i == 0:
			# (about the body's own side, whichever way the animation has turned the hips)
			t.basis = Basis(Vector3.RIGHT, deg_to_rad(turn)) * t.basis
			t.origin.y -= lerpf(hip_drop * amount, DUCK_DROP * _leg, d)
			t.origin.z -= lerpf(0.0 if _kneels else BACK * amount, DUCK_BACK, d) * _leg
		else:
			t.basis = t.basis * Basis(Vector3.RIGHT, deg_to_rad(turn))
		out.append(t)
		up = t
	return out


func _top(over: Transform3D, poses: Array, d: float) -> float:
	var head: Transform3D = _bent(over, poses, d)[-1]
	var top := -INF
	for m in _marks:
		top = maxf(top, (head * m).y)
	return top


# How far to go down to fit in `room`.
func _duck_for(over: Transform3D, poses: Array) -> float:
	var open := OPEN * amount
	tall = _top(over, poses, open)
	least = _top(over, poses, 1.0)
	if tall <= room:
		return open
	if least >= room:
		return 1.0
	var lo := open
	var hi := 1.0
	var y_lo := tall
	var y_hi := least
	var d := 0.0
	for k in 6:
		d = clampf(lerpf(lo, hi, (y_lo - room) / (y_lo - y_hi)), lerpf(lo, hi, 0.02), lerpf(lo, hi, 0.98))
		var y := _top(over, poses, d)
		if absf(y - room) < 0.0005:
			break
		if y > room:
			lo = d
			y_lo = y
		else:
			hi = d
			y_hi = y
	return d


func _know(sk: Skeleton3D) -> void:
	_for = sk
	_kneels = bends != BENDS
	_thigh = -deg_to_rad(float(bends["upperleg.l"][1])) * SKIRT if _kneels else 0.0
	_marks = PackedVector3Array()
	_trunk = []
	_over = []
	_legs = []
	_head = sk.find_bone("head")
	for n: String in TRUNK:
		var i := sk.find_bone(n)
		if i < 0:
			_trunk = []
			return   # (not a body of ours: left as it stands)
		_trunk.append([i, float(bends[n][1]) if bends.has(n) else 0.0])
	var p := sk.get_bone_parent(_trunk[0][0])
	while p >= 0:
		_over.push_front(p)
		p = sk.get_bone_parent(p)
	for s: String in ["l", "r"]:
		var b := [sk.find_bone("upperleg." + s), sk.find_bone("lowerleg." + s), sk.find_bone("foot." + s), sk.find_bone("toes." + s)]
		if b.has(-1):
			_legs = []
			return
		# the sole under the heel, the ball and the tip of the toes, flat on the floor at rest
		var foot := sk.get_bone_global_rest(b[2])
		var toes := sk.get_bone_global_rest(b[3])
		var long := toes.origin.z - foot.origin.z
		var under := func(z: float) -> Vector3: return Vector3(toes.origin.x, 0.0, z)
		b.append(foot.affine_inverse() * (under.call(foot.origin.z - 0.35 * long) as Vector3))
		b.append(foot.affine_inverse() * (under.call(toes.origin.z) as Vector3))
		b.append(toes.affine_inverse() * (under.call(toes.origin.z + 0.6 * long) as Vector3))
		_legs.append(b)
		_leg = sk.get_bone_rest(b[1]).origin.length() + sk.get_bone_rest(b[2]).origin.length()


# The top of whatever is on this head: the hair (nothing on a body stands higher at rest) and what hangs on the head bone.
static func marks(sk: Skeleton3D, head: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var rest := sk.get_bone_global_rest(head)
	var top := rest.origin.y + 0.2
	var on: BoneAttachment3D
	for n in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.get_parent() == sk:
			top = maxf(top, mi.get_aabb().end.y)
			continue
		on = null
		var xf := mi.transform
		var p := mi.get_parent()
		while p != null and p != sk:
			if p is BoneAttachment3D:
				on = p
				break
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		if on != null and on.bone_name == "head":
			var box := mi.get_aabb()
			for k in 8:
				out.append(xf * box.get_endpoint(k))
	var h := top - rest.origin.y
	var inv := rest.affine_inverse()
	# (of a crown only its outermost points: some are fifty small pieces)
	if out.size() > 40:
		var all := out
		out = PackedVector3Array()
		for k in 24:
			var d := Vector3(cos(TAU * k / 8.0), [0.4, 1.2, 3.0][k / 8], sin(TAU * k / 8.0))
			var best := all[0]
			for v in all:
				if v.dot(d) > best.dot(d):
					best = v
			out.append(best)
	for q: Vector3 in [Vector3(0, h, 0.02), Vector3(0, h * 0.92, 0.1), Vector3(0, h * 0.7, 0.17), Vector3(0, h * 0.92, -0.1), Vector3(0, h * 0.7, -0.17)]:
		out.append(inv * (rest.origin + q))
	return out
