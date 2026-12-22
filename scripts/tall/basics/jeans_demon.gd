# Black jeans for any demon: a studded belt with a horned buckle and a chain at one hip, ember-red piping and stitching, a red check
# patch sewn on one knee, frayed hems piled over charcoal sneakers. A plain tail in the wearer's own skin.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "JeansDemon"
const LABEL := "Black jeans"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "jeans",
	"cloth": "#24252c",
	"worn": "#3c3f4b",
	"stitch": "#e04a20",
	"stitch_w": 0.0009,
	"metal": "#b8b4b0",
	"stack": 0.0085,
	"fray": "#a09aa0",
	"belt": {"kind": "leather", "col": "#1a171a", "buckle": "horns", "metal": "#c4c0bc", "gem": "#ff6a1e", "studs": true, "chain": true},
	"pocket_edge": "#a82a22",
	"pipes": [{"x": 0.0, "col": "#cc3420", "r": 0.0034}],
	"patch": {"col": "#c42a24", "stitch": "#f0d8a8"},
	"check2": "#f0c070",
	"shoe": "#2a282c",
	"toe": "#d8d0c4",
	"sole": "#d8d0c4",
	"lace": "#d8401e",
	"sock": "#8a2020",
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
