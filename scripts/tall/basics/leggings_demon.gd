# STUB (a copy of jeans_demon.gd): not built yet.
# Black jeans over charcoal sneakers, for any demon, with a plain tail in the wearer's own skin.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "LeggingsDemon"
const LABEL := "Skirt and leggings"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "jeans",
	"cloth": "#202127",
	"worn": "#30323b",
	"stitch": "#5f5146",
	"metal": "#8a8078",
	"shoe": "#2a282c",
	"toe": "#d8d0c4",
	"sole": "#d8d0c4",
	"lace": "#cfc7bb",
	"sock": "#38343a",
	"tail": {},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Cloth.bottom(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
