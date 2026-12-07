# The tall Mage angel bare-headed (Ted's KayKit Mage had a ":bare" head: "the hat is a hat"): the same Mage as
# tall_mage.gd, her hair loose under a fine gold circlet with a crescent moon holding a glowing crystal; the team halos
# sit on her hair's own hull.
extends RefCounted

const M = preload("res://scripts/tall/tall_mage.gd")
const NAME := "TallMageBare"
const LABEL := "Mage (no hat)"
const ROLE := "angel"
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
