# A long gown's legs: after the animation poses the skeleton (and before the crouch bends it), the legs swing only
# part of the way from rest, so a knee raised by the walk or run never pushes out through the front of the skirt
# (KayKit's walk lifts the knee high: fine on chibi legs, a tent pole under a floor-length gown). Crouched, the
# crouch's own bend comes on top, so the swing shrinks further (`crouched`). Nobody sees the feet slide under the hem.
extends SkeletonModifier3D

# bone -> how much of the animated swing it keeps standing, and crouched
var keep := {"upperleg.l": 0.45, "upperleg.r": 0.45, "lowerleg.l": 0.55, "lowerleg.r": 0.55}
var crouched := {"upperleg.l": 0.12, "upperleg.r": 0.12, "lowerleg.l": 0.3, "lowerleg.r": 0.3}

# Looked up once a skeleton, not every frame:
var _for: Skeleton3D
var _bones := []          # [bone, its share standing, its share crouched]
var _crouch: Node         # crouch_modifier.gd's node (it is added after this one: looked for until it is there)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if sk != _for:
		_for = sk
		_crouch = null
		_bones = []
		for bone in keep:
			var i := sk.find_bone(bone)
			if i >= 0:
				_bones.append([i, float(keep[bone]), float(crouched[bone])])
	if not is_instance_valid(_crouch):
		_crouch = null
		for m in sk.get_children():
			if m != self and m is SkeletonModifier3D and m.get("bends") != null:
				_crouch = m
	var c := clampf(_crouch.amount, 0.0, 1.0) if _crouch != null else 0.0
	for e: Array in _bones:
		var b: int = e[0]
		var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, rest.slerp(sk.get_bone_pose_rotation(b), lerpf(e[1], e[2], c)))
