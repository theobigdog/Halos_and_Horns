# A black baseball T-shirt for any demon: oxblood raglan sleeves, orange flat-lock seams, a grinning horned flame on the chest, a torn
# hem with an oxblood layer showing through it. Dark leathery wings.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's TEE lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "TeeDemon"
const LABEL := "Charcoal T-shirt"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "tee",
	"cloth": "#26252b",
	"stitch": "#47454b",
	"rib": "#7c1f28",
	"band": 1.2,
	"neck_edge": "#e0601c",
	"raglan": "#7c1f28",
	"flat": "#d8581c",
	"cuff": {"col": "#26252b", "edge": "#e0601c", "h": 0.032},
	"print": "flame",
	"print_at": [0.0, 1.58, 0.15],
	"print_cols": ["#cf2a1a", "#ff8a1e", "#efe0c0"],
	"hem_cut": "torn",
	"under": {"col": "#7c1f28", "drop": 0.026, "edge": "#e0601c"},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Cloth.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a2226"), Color("#120b0d"), Color("#24141a"), Color("#a03a2c"))
