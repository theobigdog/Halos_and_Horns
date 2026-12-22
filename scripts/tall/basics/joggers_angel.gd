# STUB (a copy of jeans_angel.gd): not built yet.
# Pale blue jeans with a small turn-up and plain white sneakers, for any angel.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "JoggersAngel"
const LABEL := "Joggers"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "jeans",
	"cloth": "#7fa3c8",
	"stitch": "#f0e2c0",
	"turnup": 0.034,
	"hem": 0.112,
	"shoe": "#f6f3ea",
	"sole": "#fdfcf8",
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
