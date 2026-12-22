# STUB (a copy of shorts_angel.gd): not built yet.
# Knee-length cream shorts, white socks and pale blue sneakers, for any angel.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS, with SHORTS over it, lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "PleatsAngel"
const LABEL := "Pleated skirt"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shorts",
	"cloth": "#d6c4a0",
	"worn": "#dfd0b1",
	"stitch": "#ad986d",
	"metal": "#d9c79a",
	"shoe": "#a9c9e2",
	"sole": "#fdfcf8",
	"sock_top": 0.27,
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
