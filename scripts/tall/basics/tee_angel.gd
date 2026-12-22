# A cream ringer T-shirt for any angel: sky-blue ribbed collar and turned cuffs corded in gold, a ring of light over a pair of
# spread wings printed on the chest, a shirt-tail hem with a pale blue layer under it. Plain white wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's TEE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "TeeAngel"
const LABEL := "Cream T-shirt"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "tee",
	"cloth": "#eee0c2",
	"stitch": "#c39a4a",
	"rib": "#6fa6d8",
	"band": 1.35,
	"neck_edge": "#d9a036",
	"cuff": {"col": "#6fa6d8", "edge": "#d9a036", "h": 0.036},
	"print": "halo",
	"print_at": [0.0, 1.595, 0.15],
	"print_cols": ["#5f9fd8", "#d2942a", "#fffaf0"],
	"hem_cut": "tail",
	"under": {"col": "#a4cbe8", "drop": 0.032},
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
