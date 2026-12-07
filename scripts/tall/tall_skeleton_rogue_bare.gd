# The tall Skeleton Rogue with his hood off (the KayKit Skeleton_Rogue had a ":bare" head): the same rogue as
# tall_skeleton_rogue.gd, a crimson pirate bandana with bone-white dots knotted round his skull in place of the hood,
# the brand on its front and the knife pinning it to his skull; the team's horns come up through the bandana.
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script.)
extends RefCounted

const R = preload("res://scripts/tall/tall_skeleton_rogue.gd")
const NAME := "TallSkeletonRogueBare"
const LABEL := "Skeleton Rogue (no hood)"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	R.add_as(sk, slot, role, skin_hex, true)


static func hull() -> PackedVector3Array:
	return R.hull_as(true)


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return R.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return R.wings(skin)
