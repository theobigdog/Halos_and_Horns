# A deep plum bomber jacket for any demon over a black T-shirt: a ribbed black standing collar, cuffs and hem with two ember stripes,
# a metal zip open to mid chest (its pull a little spade tail), slanted zipped pockets, quilted black shoulders with a few studs, flames
# stitched up one sleeve. Dark leathery wings.
# A basic (fronts.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (fronts.gd's JACKET lists them all).
extends RefCounted

const Fronts = preload("res://scripts/tall/basics/fronts.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "ZipDemon"
const LABEL := "Plum bomber jacket"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "jacket",
	"cloth": "#4d2358",
	"stitch": "#8a5596",
	"rib": "#211e25",
	"stripes": "#e8661e",
	"tee": "#26242a",
	"metal": "#cfccc8",
	"paint": {"col2": "#26232a", "col3": "#e0601c", "arm_x": 0.35, "print_kind": 5, "print_at": Vector3(0.92, 0.23, 7.0), "pr1": "#d8401c", "pr2": "#f6a02c", "pr3": "#ffc04a"},
	"studs": "#d2cfca",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Fronts.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a2226"), Color("#120b0d"), Color("#24141a"), Color("#a03a2c"))
