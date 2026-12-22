# An oxblood hoodie for any demon, its hood down: flames of black cloth corded in ember orange up from the hem and cuffs, a black lining,
# two soft cloth horns sewn on the hood, a black pocket, black cords with metal ends. Dark leathery wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's HOODIE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "HoodieDemon"
const LABEL := "Oxblood hoodie"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "hoodie",
	"cloth": "#6a1a24",
	"stitch": "#8e3a40",
	"lining": "#1c1a1f",
	"rib": "#1f1d22",
	"cord": "#1f1d22",
	"tip": "#c8c4c0",
	"cord_r": 0.0056,
	"hood_edge": "#e0601c",
	"pocket_col": "#1f1d22",
	"pocket_edge": "#ee6c1e",
	"horns": {"col": "#26242a", "tip": "#e0601c"},
	"flames": {"col": "#1f1d22", "edge": "#ee6c1e"},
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
