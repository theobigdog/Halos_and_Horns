# A sky-blue hoodie for any angel, its hood down: a cream cloud over the shoulders and chest corded in gold, a cream lining strewn
# with gold stars, thick cream cords, two-stripe ribbing, a gold feather stitched on its pocket. Plain white wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's HOODIE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "HoodieAngel"
const LABEL := "Sky hoodie"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "hoodie",
	"cloth": "#7fb0de",
	"stitch": "#5f94c8",
	"lining": "#f3e9d2",
	"stars": true,
	"star": "#d9982a",
	"cord": "#fbf3df",
	"tip": "#e0a83c",
	"cord_r": 0.0056,
	"rib": "#6a9fd2",
	"stripes": "#f6ecd6",
	"yoke": {"col": "#f3e9d2", "edge": "#d9a036", "y": 1.655, "x": 0.4, "deep": 0.05},
	"feather": {"col": "#e6b04a", "rib": "#fff0c8"},
	"pocket_edge": "#d9a036",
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
