# The tall Hooded Rogue: the tall Rogue (tall_rogue.gd) with her hood up, as the KayKit Rogue_Hooded head goes on the
# Rogue's body. Everything is built there; this only says "hooded" (the hood fitted over her head in place of the cowl
# on her back, no ponytail, the feather tuft on the hood) and gives the halos the hood's top to sit on.
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script, and a subclass can't
# give its parent's constants new values.)
extends RefCounted

const R = preload("res://scripts/tall/tall_rogue.gd")
const NAME := "TallRogueHooded"
const LABEL := "Hooded Rogue"
const ROLE := "angel"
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
