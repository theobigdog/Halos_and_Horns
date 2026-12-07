# The tall Knight's cape and tabard, bone-driven (round 4; the brief: "a tabard or cape that sways, bone-driven"). The
# same idea as Krampus's coat panels (krampus.gd CoatPanels): helper bones added to the skeleton with their rest exactly
# on a body bone, so without this node the cloth just rides that bone; every frame, after the animation and the crouch,
# this turns each helper about a pivot so the cloth swings like cloth and never goes through the legs.
#
#  - cape.l / cape.r: children of the chest, turning about the cape's hanging line across his upper back (CAPE_PIVOT).
#    Each half hangs toward the world's down (partly: a cape is stiff wool, it swings rather than drops), streams back
#    as he runs, swings on its spring when he starts, stops and turns, and stirs while he stands about. Underneath all
#    that is a floor it may never come in past: far enough back that both legs (thigh, knee, calf, heel, toes) and the
#    seat of his armour stay in front of it, worked out every frame from where they are (a sprint's heel kicks the cape
#    out behind him instead of going through it).
#  - tabard / tabard.mid / tabard.lo: the tabard's front flap below the belt as a chain of three, each a child of the
#    one above, turning about TABARD_FOLDS (under the belt, then two folds down it). A thigh raised high pushes the top
#    out so it lies along the thigh; each piece further down is kept clear of the legs from wherever the piece above
#    left its fold, and otherwise hangs toward his hips' down, so the hem falls off the front of the knee. (One stiff
#    board, and then two, swung up level with the thigh and stuck out past the knee like a plank.)
#
# The meshes are written with stand-in bones (tall_kit's Bag only knows the rig's own bones): the IK helpers nothing is
# skinned to, swapped for the real helpers when the cloth is put on a skeleton (remapped), as Krampus's coat does.
extends SkeletonModifier3D

const K = preload("res://scripts/tall/tall_kit.gd")

const BONES := ["cape.l", "cape.r", "tabard", "tabard.mid", "tabard.lo"]
const PARENTS := ["chest", "chest", "hips", "tabard", "tabard.mid"]
const FALLBACK := ["chest", "chest", "hips", "hips", "hips"]     # (what the cloth rides if the helpers couldn't be added)
const STANDINS := ["elbowIK.l", "elbowIK.r", "kneeIK.l", "kneeIK.r", "heelIK.l"]
const TABARD_BONE := 2         # the chain's first in BONES

# The cape: its top lies across his upper back under the gorget, its hem at the back of his calves.
const CAPE_PIVOT := Vector3(0.0, 1.84, -0.135)     # (model space, at rest)
const CAPE_TOP := 1.85
const CAPE_HEM := 0.56
const CAPE_SLOPE := 0.087                           # how far back it leans from straight down at rest (z per unit y)
# The tabard's front flap: its top under the belt, its folds (about where a raised thigh's knee comes to the second),
# its hem a hand above the knees.
const TABARD_FOLDS := [Vector3(0.0, 1.22, 0.14), Vector3(0.0, 1.03, 0.148), Vector3(0.0, 0.88, 0.15)]
const TABARD_HEM := 0.76

const STIFF := 90.0            # spring: about 1.5 swings a second (heavier than Krampus's coat)
const DAMP := 5.5
const SHOVE := 0.016           # radians of swing per m/s2 of his acceleration
const MOST := 0.55             # the most the spring adds, radians
const STREAM := 0.05           # radians per m/s of running: the cape streams out behind him
const STREAM_MOST := 0.55
const HANG := 0.8              # how much of a lean the cape undoes by hanging toward the world's down

# Points on his legs the cloth must keep clear of: [bone, offset in model axes from the bone (at rest), radius].
# (Measured off tall_figure_m.gd plus the armour: the calf's fullest is 0.47 up, the cuisses and greaves stand 1.2 to
# 1.4 cm over the leg, the knee cops 4 cm.)
const KEEP := [
	["upperleg", Vector3(0, 0.0, 0), 0.11], ["upperleg", Vector3(0, -0.2, 0.01), 0.105], ["upperleg", Vector3(0, -0.4, 0.015), 0.095],
	["lowerleg", Vector3(0, 0.0, 0.0), 0.095], ["lowerleg", Vector3(0, -0.15, -0.01), 0.09], ["lowerleg", Vector3(0, -0.3, -0.02), 0.08],
	["foot", Vector3(0, 0.0, 0), 0.07], ["toes", Vector3(0, 0.0, 0), 0.06],
]
# The seat of his armour (the fauld behind), in the hips' rest frame: the cape keeps behind it.
const SEAT := [Vector3(0.1, 1.1, -0.185), Vector3(-0.1, 1.1, -0.185), Vector3(0.0, 1.16, -0.18)]

var _b := []
var _chest := -1
var _hips := -1
var _keep := []                # [bone index, offset (bone space), radius] for both legs
var _th := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]     # spring angles [pitch, roll]
var _om := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _t := 0.0
var _ph := 0.0
var _last := Vector3.ZERO
var _vel := Vector3.ZERO
var _acc := Vector3.ZERO
var _yaw := 0.0
var _spin := 0.0
var _known := false
var _ordered := false


# Adds the helper bones (once; false if the skin was made already without them: the cloth then rides FALLBACK).
static func ensure_bones(sk: Skeleton3D) -> bool:
	if sk.find_bone(BONES[0]) >= 0:
		return true
	if sk.has_meta("tall_skin") or sk.find_bone("chest") < 0 or sk.find_bone("hips") < 0:
		return false
	for i in BONES.size():
		var j := sk.add_bone(BONES[i])
		sk.set_bone_parent(j, sk.find_bone(PARENTS[i]))
		sk.set_bone_rest(j, Transform3D.IDENTITY)
		sk.reset_bone_pose(j)
	return true


# A mesh with the stand-in bones swapped for the helpers (or for FALLBACK).
static func remapped(mesh: ArrayMesh, sk: Skeleton3D, helpers: bool) -> ArrayMesh:
	var key := "helpers" if helpers else "parents"
	if mesh.has_meta(key):
		return mesh.get_meta(key)
	var swap := {}
	for i in BONES.size():
		swap[K.bone_index(STANDINS[i])] = sk.find_bone(BONES[i]) if helpers else K.bone_index(FALLBACK[i])
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	for i in bones.size():
		if swap.has(bones[i]):
			bones[i] = swap[bones[i]]
	arr[Mesh.ARRAY_BONES] = bones
	var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	mesh.set_meta(key, out)
	return out


# The cape's rest line: where its middle hangs at height y (z), below the part that lies on his back.
static func cape_z(y: float) -> float:
	return CAPE_PIVOT.z - (CAPE_PIVOT.y - y) * CAPE_SLOPE


# A rotation by `a` (pitch about his left-right axis, roll about his front-back axis) about `pivot` (model space at
# rest), as a helper's local pose under a parent whose rest basis is the identity.
static func turn_about(b: Basis, pivot: Vector3, parent_rest: Transform3D) -> Transform3D:
	var p := parent_rest.affine_inverse() * pivot
	return Transform3D(b, p - b * p)


# How far a stiff strip hanging from `pivot` (straight down at rest, `rest` radians toward +z) must turn toward +z
# (sign 1, the tabard) or -z (sign -1, the cape) so that every point [q, radius] within `reach` of the pivot stays on
# the far side of it. (All in one rest frame; the yz plane only.)
static func clear_of(pts: Array, pivot: Vector3, reach: float, sign: float, rest: float) -> float:
	var need := -0.6
	for e in pts:
		var q: Vector3 = e[0]
		var r: float = e[1]
		var dz := (q.z - pivot.z) * sign
		var dy := pivot.y - q.y
		var dist := Vector2(dz, dy).length()
		if dist < 0.06 or dist > reach + r or dy < -r:
			continue
		need = maxf(need, atan2(dz, dy) + asin(clampf(r / dist, 0.0, 1.0)) - rest)
	return need


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if not _ordered:
		# (after the crouch and anything else that bends the body: the rig adds those after the body is built)
		_ordered = true
		if get_index() < get_parent().get_child_count() - 1:
			get_parent().move_child.call_deferred(self, -1)
	if _b.is_empty():
		for n in BONES:
			_b.append(sk.find_bone(n))
		_chest = sk.find_bone("chest")
		_hips = sk.find_bone("hips")
		for s in ["l", "r"]:
			for k in KEEP:
				var bi := sk.find_bone(k[0] + "." + s)
				if bi >= 0:
					var off: Vector3 = k[1]
					_keep.append([bi, off, k[2]])
		_ph = float(get_instance_id() % 1000) * 0.37
	if _b.has(-1) or _chest < 0 or _hips < 0:
		return
	var dt := clampf(delta, 0.0, 1.0 / 20.0)
	_t += dt
	var chest_rest := sk.get_bone_global_rest(_chest)
	var hips_rest := sk.get_bone_global_rest(_hips)
	var chest_pose := sk.get_bone_global_pose(_chest)
	var hips_pose := sk.get_bone_global_pose(_hips)
	# skeleton space -> where that point would be at rest relative to the chest (and to the hips)
	var to_chest := chest_rest * chest_pose.affine_inverse()
	var to_hips := hips_rest * hips_pose.affine_inverse()

	# his own motion in the world, in his own frame (smoothed: other players' bodies move in steps)
	var g := sk.global_transform
	var at := g * hips_pose.origin
	var yaw := g.basis.get_euler().y
	var shove := Vector3.ZERO
	var fwd := 0.0
	if _known and dt > 0.0:
		var v := (at - _last) / dt
		var nv := _vel.lerp(v, 1.0 - exp(-dt * 10.0))
		_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 8.0))
		_vel = nv
		_spin = lerpf(_spin, wrapf(yaw - _yaw, -PI, PI) / dt, 1.0 - exp(-dt * 6.0))
		var inv := g.basis.orthonormalized().inverse()
		shove = inv * _acc
		fwd = (inv * _vel).z
		if not shove.is_finite() or shove.length() > 60.0:
			shove = Vector3.ZERO
		if not is_finite(fwd):
			fwd = 0.0
	_known = true
	_last = at
	_yaw = yaw
	var down := (g.basis * chest_pose.basis).orthonormalized().inverse() * Vector3.DOWN
	var down_h := (g.basis * hips_pose.basis).orthonormalized().inverse() * Vector3.DOWN

	# where his legs are, in the chest's rest frame (for the cape) and the hips' (for the tabard)
	var legs_c := []
	var legs_h := []
	for k in _keep:
		var bp := sk.get_bone_global_pose(k[0])
		var br := sk.get_bone_global_rest(k[0])
		var q := bp * (br.basis.inverse() * (k[1] as Vector3))
		legs_c.append([to_chest * q, k[2]])
		legs_h.append([to_hips * q, k[2]])
	for s: Vector3 in SEAT:
		legs_c.append([to_chest * (hips_pose * (hips_rest.affine_inverse() * s)), 0.012])
	var cape_floor := clear_of(legs_c, CAPE_PIVOT, CAPE_PIVOT.y - CAPE_HEM + 0.04, -1.0, atan(CAPE_SLOPE))

	var hang := Vector2(atan2(-down.z, -down.y), 0.0) * HANG
	var hang_h := atan2(down_h.z, -down_h.y) * 0.7
	var stream := clampf(fwd * STREAM, 0.0, STREAM_MOST)
	var aims := [
		hang + Vector2(stream, stream * 0.15), hang + Vector2(stream, stream * 0.15),
		Vector2(hang_h - clampf(fwd * 0.02, 0.0, 0.2), 0.0), Vector2(hang_h, 0.0), Vector2(hang_h, 0.0),
	]
	var pushes := [
		Vector2(shove.z, -shove.x) * SHOVE + Vector2(0.0, absf(_spin) * 0.05),
		Vector2(shove.z, shove.x) * SHOVE + Vector2(0.0, absf(_spin) * 0.05),
		Vector2(-shove.z, 0.0) * SHOVE * 0.7, Vector2(-shove.z, 0.0) * SHOVE * 0.5, Vector2(-shove.z, 0.0) * SHOVE * 0.4,
	]
	var fold: Vector3 = TABARD_FOLDS[0]     # where the chain's current piece hangs from, as posed (hips' rest frame)
	var a_above := 0.0                      # the piece above's whole turn
	for i in BONES.size():
		var stir := Vector2(0.035 * sin(_t * 1.05 + _ph + i * 1.9) + 0.012 * sin(_t * 2.2 + i * 0.7),
				0.02 * sin(_t * 0.8 + _ph * 1.3 + i * 2.3))
		var floor_x := cape_floor
		var top := Vector3.ZERO
		var seg := Vector3.ZERO
		if i >= TABARD_BONE:
			# a piece of the tabard's chain: clear of the legs from where the piece above left its fold (its whole
			# turn from rest, all measured in the hips' rest frame)
			var c := i - TABARD_BONE
			top = TABARD_FOLDS[c]
			var end: Vector3 = Vector3(0.0, TABARD_HEM - 0.045, top.z) if c == TABARD_FOLDS.size() - 1 else TABARD_FOLDS[c + 1]
			seg = end - top
			floor_x = clear_of(legs_h, fold, seg.length() + 0.03, 1.0, atan2(seg.z, -seg.y))
		var aim: Vector2 = aims[i] + (stir + pushes[i]).clamp(Vector2(-MOST, -MOST), Vector2(MOST, MOST))
		aim.x = maxf(aim.x, floor_x)
		var th: Vector2 = _th[i]
		var om: Vector2 = _om[i]
		om += (STIFF * (aim - th) - DAMP * om) * dt
		th += om * dt
		th = th.clamp(Vector2(-1.2, -0.3), Vector2(1.5, 0.5))
		_th[i] = th
		_om[i] = om
		var a := Vector2(maxf(th.x, floor_x), th.y)
		var xf: Transform3D
		if i < TABARD_BONE:
			var side := -1.0 if i == 1 else 1.0
			xf = turn_about(Basis(Vector3.BACK, maxf(a.y, 0.0) * side) * Basis(Vector3.RIGHT, a.x), CAPE_PIVOT, chest_rest)
		else:
			# its own turn (under its parent piece) is its whole turn less the one above's, about its rest fold
			var whole := minf(a.x, 1.5)
			var roll := a.y * 0.3 if i == TABARD_BONE else 0.0
			xf = turn_about(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -(whole - a_above)), top, hips_rest)
			fold += Basis(Vector3.RIGHT, -whole) * seg
			a_above = whole
		sk.set_bone_pose_position(_b[i], xf.origin)
		sk.set_bone_pose_rotation(_b[i], xf.basis.get_rotation_quaternion())
