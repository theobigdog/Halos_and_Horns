# A crouch for sneaking (Ted, Nov 20; the KayKit packs have no crouch animation): after the normal
# animation poses the skeleton each frame, this bends the knees, sinks the hips and leans the body
# forward, by `amount` (0 standing .. 1 fully crouched). character_rig.gd eases it in and out.
extends SkeletonModifier3D

var amount := 0.0
var head_scale := 1.0           # demons' heads a bit bigger, so they read at a distance (Ted, Nov 21)
var hip_drop := HIP_DROP        # (TallRig.crouch sets these two for the tall body)
var bend := 1.0                 # share of BENDS' angles
var bends: Dictionary = BENDS   # (a tall body may bring its own: a gown's crouch is a sinking curtsey)

# bone -> [local axis, degrees at a full crouch]
const BENDS := {
	"upperleg.l": [Vector3.RIGHT, -62.0], "upperleg.r": [Vector3.RIGHT, -62.0],
	"lowerleg.l": [Vector3.RIGHT, 95.0], "lowerleg.r": [Vector3.RIGHT, 95.0],
	"foot.l": [Vector3.RIGHT, -35.0], "foot.r": [Vector3.RIGHT, -35.0],
	"spine": [Vector3.RIGHT, 18.0], "chest": [Vector3.RIGHT, 10.0],
	"head": [Vector3.RIGHT, -20.0],
}
const HIP_DROP := 0.18          # KayKit units the hips sink at a full crouch


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if head_scale != 1.0:
		var hb := sk.find_bone("head")
		if hb >= 0:
			sk.set_bone_pose_scale(hb, Vector3.ONE * head_scale)
	if amount <= 0.001:
		return
	for bone in bends:
		var b := sk.find_bone(bone)
		if b < 0:
			continue
		var turn := Quaternion(bends[bone][0], deg_to_rad(bends[bone][1] * amount * bend))
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * turn)
	var hips := sk.find_bone("hips")
	if hips >= 0:
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3.DOWN * hip_drop * amount)
