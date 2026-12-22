# STUB (a copy of hoodie_demon.gd): not built yet.
# A soft oxblood hoodie for any demon, its hood down, with dark leathery wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's HOODIE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "ZipDemon"
const LABEL := "Zip jacket"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "hoodie",
	"cloth": "#4a161d",
	"lining": "#2a0e13",
	"cord": "#d8cbbd",
	"tip": "#8d8580",
	"stitch": "#6e2a31",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Cloth.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a2226"), Color("#120b0d"), Color("#24141a"), Color("#a03a2c"))
