# The legs go where the body goes (Ted, Dec 6: "Whether strafing, going forward, or going backward, it just isn't
# smooth looking motion right now"). An angel's body always faces the camera, so a strafe played the forward run while
# it slid sideways. character_rig.gd works out which way the body travels against the way it faces and sets `yaw`;
# after the animation (and the crouch) have posed the skeleton, this turns the hips that far about the vertical, so
# the legs run the way the body is going, and turns the spine and chest back by the same amount between them, so the
# shoulders, the wings on the chest and the head still face ahead. Backing up, the rig plays the gait backward and
# the yaw is toward the backward direction.
extends SkeletonModifier3D

var yaw := 0.0                    # radians, about the skeleton's up (+ turns the hips toward her left)
# how the counter-turn is shared out up the back (spine + chest = 1: the shoulders square again)
const SHARE := {"spine": 0.5, "chest": 0.5}

var _hips := -1
var _chain := []                   # [bone, share], spine then chest


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or absf(yaw) < 0.0005:
		return
	if _hips < 0:
		_hips = sk.find_bone("hips")
		if _hips < 0:
			return
		for b in ["spine", "chest"]:
			var i := sk.find_bone(b)
			if i >= 0:
				_chain.append([i, SHARE[b]])
	# the hips' parent (root) as it is posed: the turn is about the skeleton's up, through its origin (under the feet)
	var parent := sk.get_bone_parent(_hips)
	var pq := Quaternion.IDENTITY
	while parent >= 0:
		pq = sk.get_bone_pose_rotation(parent) * pq
		parent = sk.get_bone_parent(parent)
	var turn := Quaternion(pq.inverse() * Vector3.UP, yaw)
	var hq := turn * sk.get_bone_pose_rotation(_hips)
	sk.set_bone_pose_rotation(_hips, hq)
	sk.set_bone_pose_position(_hips, turn * sk.get_bone_pose_position(_hips))
	# back up the spine: each bone turned back about the up as its own parent now sees it
	var g := pq * hq
	for c in _chain:
		var q := sk.get_bone_pose_rotation(c[0])
		q = Quaternion(g.inverse() * Vector3.UP, -yaw * c[1]) * q
		sk.set_bone_pose_rotation(c[0], q)
		g = g * q
