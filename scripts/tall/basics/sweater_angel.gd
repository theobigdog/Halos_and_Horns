# STUB (a copy of hoodie_angel.gd): not built yet.
# A soft sky-blue hoodie for any angel, its hood down, with plain white wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's HOODIE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "SweaterAngel"
const LABEL := "Knit sweater"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "hoodie",
	"cloth": "#86b0d6",
	"lining": "#e6eef2",
	"cord": "#fbf7ec",
	"stitch": "#6d9cc4",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Cloth.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fdfcf8", "cream": "#f3ede0", "shade": "#d3d8e4", "edge": "#efe3c4", "tip_k": 0.0})
