# The tall Hooded Rogue (the Wardrobe's "Hooded Rogue"): the tall Rogue (tall_rogue.gd) as she is now, hood up over
# her own head (rogue_angel_head.gd), braid out over her shoulder, wings from rogue_wings.gd. Everything is built in
# tall_rogue.gd; this gives the Wardrobe her name and the halos the hood's top to sit on.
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
