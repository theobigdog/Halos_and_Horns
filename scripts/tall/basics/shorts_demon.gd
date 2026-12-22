# Knee-length charcoal shorts and leather sandals, for any demon, with a plain tail in the wearer's own skin.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS, with SHORTS over it, lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "ShortsDemon"
const LABEL := "Charcoal shorts"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shorts",
	"cloth": "#2b282e",
	"worn": "#343138",
	"stitch": "#4d474f",
	"metal": "#8a8078",
	"feet": "sandal",
	"strap": "#4a2f22",
	"footbed": "#8a6547",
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
