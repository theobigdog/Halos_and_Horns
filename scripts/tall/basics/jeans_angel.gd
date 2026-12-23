# Pale blue jeans for any angel: a honey leather belt with a winged gold buckle, gold topstitching, feathers embroidered up his
# left leg, cream turn-ups corded in gold, white sneakers.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "JeansAngel"
const LABEL := "Pale jeans"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "jeans",
	"cloth": "#7aa2cc",
	"worn": "#a9c8e4",
	"stitch": "#e2a838",
	"stitch_w": 0.0009,
	"metal": "#e0a83c",
	"turnup": 0.05,
	"turnup_col": "#f4ead2",
	"turnup_edge": "#d9a036",
	"hem": 0.112,
	"shoe": "#f6f3ea",
	"toe": "#d8b26a",
	"sole": "#fdfcf8",
	"belt": {"kind": "leather", "col": "#b8702c", "buckle": "wings", "metal": "#f0b840", "gem": "#7fc4f0"},
	"pocket_edge": "#e2b45a",
	"feather": {"col": "#fdf6e4", "col2": "#eab84e", "rib": "#d9982a"},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Cloth.bottom(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
