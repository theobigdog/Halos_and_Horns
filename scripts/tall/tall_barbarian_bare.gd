# The tall Barbarian bare-headed (round 4): tall_barbarian.gd with the bear hood off, the original's gold circlet on his
# brow instead (its sun, white feathers at his temples). Everything else is that script's; halos fit his own head.
extends RefCounted

const B = preload("res://scripts/tall/tall_barbarian.gd")
const BH = preload("res://scripts/tall/tall_barbarian_head.gd")

const NAME := "TallBarbarianBare"
const LABEL := "Barbarian (no helmet)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	B.build(sk, slot, role, skin_hex, false)


static func hull() -> PackedVector3Array:
	return BH.hull(false)


static func crown(h: PackedVector3Array) -> Node3D:
	return B.crown(h)


static func wings(skin := "") -> Node3D:
	return B.wings(skin)
