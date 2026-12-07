# The tall Skeleton Warrior bare-headed (KayKit's Skeleton_Warrior had a ":bare" head: the helm is a hat): the same
# warrior as tall_skeleton_warrior.gd, its skull showing KayKit's mended head, a crack glowing from inside like its eyes,
# rusty staples across it and a rusty nail driven into the crown. The team horns grow from the bare skull.
extends RefCounted

const W = preload("res://scripts/tall/tall_skeleton_warrior.gd")
const NAME := "TallSkeletonWarriorBare"
const LABEL := "Skeleton Warrior (no helmet)"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	W.add_body(sk, slot, role, skin_hex, false)


static func hull() -> PackedVector3Array:
	return W.hull_for(false)


static func crown(h: PackedVector3Array) -> Node3D:
	return W.crown(h)


static func wings(skin := "") -> Node3D:
	return W.wings(skin)
