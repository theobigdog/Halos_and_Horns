# The tall Skeleton Mage bare-headed (KayKit's Skeleton Mage had a ":bare" head too: "the hat is a hat"): the same
# necromancer as tall_skeleton_mage.gd, his skull cracked and glowing through the cracks like his eyes (the skeleton
# figure's own cracks), his war paint, and the candle stub melted onto his crown, its moth still circling. The team
# horns sit on the skull's own hull.
extends RefCounted

const M = preload("res://scripts/tall/tall_skeleton_mage.gd")
const NAME := "TallSkeletonMageBare"
const LABEL := "Skeleton Mage (no hat)"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = M.CROUCH


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	M.add_body(sk, slot, role, skin_hex, false)


static func hull() -> PackedVector3Array:
	return M.hull_for(false)


static func crown(h: PackedVector3Array) -> Node3D:
	return M.crown(h)


static func wings(skin := "") -> Node3D:
	return M.wings(skin)
