# A long gown's legs: after the animation poses the skeleton (and before the crouch bends it), the legs swing only
# part of the way from rest, so a knee raised by the walk or run never pushes out through the front of the skirt
# (KayKit's walk lifts the knee high: fine on chibi legs, a tent pole under a floor-length gown). Crouched, the
# crouch's own bend comes on top, so the swing shrinks further (`crouched`). Nobody sees the feet slide under the hem.
extends SkeletonModifier3D

# bone -> how much of the animated swing it keeps standing, and crouched
var keep := {"upperleg.l": 0.45, "upperleg.r": 0.45, "lowerleg.l": 0.55, "lowerleg.r": 0.55}
var crouched := {"upperleg.l": 0.12, "upperleg.r": 0.12, "lowerleg.l": 0.3, "lowerleg.r": 0.3}


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var c := 0.0
	for m in sk.get_children():
		if m != self and m is SkeletonModifier3D and m.get("bends") != null:
			c = clampf(m.amount, 0.0, 1.0)
	for bone in keep:
		var b := sk.find_bone(bone)
		if b < 0:
			continue
		var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var k: float = lerpf(keep[bone], crouched[bone], c)
		sk.set_bone_pose_rotation(b, rest.slerp(sk.get_bone_pose_rotation(b), k))
