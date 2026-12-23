# The Cattywampus Tree-topper (Dec 17, the owner's note: "We want to have a derpy angel", after her own picture): a head
# variant on the Tree-topper's body. Her head, neck and long hair are treetopper_derpy_head.gd (the shared women's face
# at the women's own size and neck: since Dec 20 crossed hard, crooked teeth, drool, messy copper hair); her ivory
# and gold gown, wings and star crown are the Tree-topper's (treetopper.gd), unchanged. Whatever she wears on her head
# hangs crooked (crown_tilt(): characters.gd tilts the crown, halo or horns on her head by it).
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script.)
extends RefCounted

const TT = preload("res://scripts/tall/treetopper.gd")
const H = preload("res://scripts/tall/treetopper_derpy_head.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const NAME := "TreetopperDerpy"
const LABEL := "Tree-topper (Cattywampus)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = TT.CROUCH
const PALETTE = H.PALETTE

# Her crown hanging cattywampus (the owner: "any halo paired with that head hanging cattywampus"): rolled CROWN_ROLL
# degrees down toward her right about the top of her head, and slipped down and over that way a little.
const CROWN_ROLL := 24.0
const CROWN_SLIP := Vector3(-0.012, -0.016, 0.0)


# The tilt, in head-bone space (where Characters puts a crown on her head): crown.transform = crown_tilt() * it.
static func crown_tilt() -> Transform3D:
	var pivot := H.crown_point()
	var roll := Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(CROWN_ROLL)), Vector3.ZERO)
	var m := Transform3D(Basis(), pivot + CROWN_SLIP) * roll * Transform3D(Basis(), -pivot)
	var to_bone := K.space("head")
	return to_bone * m * to_bone.affine_inverse()


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	if slot == "head":
		# (her neck is fitted to the Tree-topper's bodice: its cup and neckline set while it is built)
		var was := [F.cup, F._oy, F._ow, F._op]
		F.use_cup(F.CUP_C)
		F.use_open(TT.NECK_V[0], TT.NECK_V[1], TT.NECK_V[2])
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		H.add(sk, role, pal)
		F.use_cup(was[0])
		F.use_open(was[1], was[2], was[3])
	else:
		TT.add(sk, slot, role, skin_hex)


static func hull() -> PackedVector3Array:
	return H.hull()


# How much further back than her hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: the stray
# hairs standing out of her mop.
static func crown_behind() -> float:
	return 0.095


# She wears the Tree-topper's star crown, fitted to her own head (and tilted by crown_tilt() where it is put on).
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return TT.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return TT.wings(skin)
