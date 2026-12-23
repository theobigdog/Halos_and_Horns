# A long-sleeved henley for any angel: soft sage waffle knit with a cream collar band, placket and cuffs corded in gold, three gold
# buttons (the top one undone), a gold feather stitched at the heart, cream elbow patches in big stitches. Plain white wings.
# A basic (knits.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (knits.gd's HENLEY lists them all).
extends RefCounted

const Knits = preload("res://scripts/tall/basics/knits.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "HenleyAngel"
const LABEL := "Long-sleeved henley"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "henley",
	"cloth": "#9fb893",
	"stitch": "#cf9a38",
	"trim": "#f1e6cd",
	"cord": "#d39a30",
	"button": "#e0aa3e",
	"feather": {"col": "#dda43a", "rib": "#fff0c8"},
	"patch": {"col": "#f1e6cd", "stitch": "#c98f2c"},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Knits.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fdfcf8", "cream": "#f3ede0", "shade": "#d3d8e4", "edge": "#efe3c4", "tip_k": 0.0})
