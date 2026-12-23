# A short flared skirt for any demon: a dark red check with a torn hem over a red ruffle, a studded belt, leggings striped black and
# purple, buckled black ankle boots with little spikes. A plain tail in the wearer's own skin.
# A basic (skirt.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (skirt.gd's FLARED lists them all).
extends RefCounted

const Skirt = preload("res://scripts/tall/basics/skirt.gd")
const DemonTail = preload("res://scripts/tall/demon_tail.gd")   # (named here so piece_cache.gd finds the tail's sway script and can keep this piece)

const NAME := "LeggingsDemon"
const LABEL := "Skirt and leggings"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = Skirt.CROUCH
const LOOK := {
	"cloth": "#7e1c22",
	"check2": "#c0442c",
	"stitch": "#c23a24",
	"hem_edge": "#17151a",
	"ruffle": "#8c1c24",
	"waist": "#1c1a1e",
	"belt": {"kind": "leather", "col": "#1a171a", "buckle": "frame", "metal": "#c4c0bc", "studs": true},
	"legs": ["#1d1b21", "#6b35a0"],
	"welt": "#8a52c4",
	"tail": {},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Skirt.flared(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
