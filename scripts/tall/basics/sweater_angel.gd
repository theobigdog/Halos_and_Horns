# A chunky honey-gold sweater for any angel: three raised cables up the front, a band of sky-blue stars over cream clouds knitted
# across the chest and sleeves, a thick ribbed collar, hem and cuffs with two cream stripes. Plain white wings.
# A basic (knits.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (knits.gd's SWEATER lists them all).
extends RefCounted

const Knits = preload("res://scripts/tall/basics/knits.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "SweaterAngel"
const LABEL := "Cable-knit sweater"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "sweater",
	"cloth": "#dca23a",
	"rib": "#cf9330",
	"stripes": "#f6ecd6",
	"paint": {"col2": "#f7eeda", "col3": "#5f9fd8", "band_at": Vector2(1.578, -0.5)},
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
