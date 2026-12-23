# Soft cream joggers for any angel: a broad ribbed waist tied with a gold-tipped cord, a sky-blue stripe corded in gold down each leg,
# pockets edged in gold, thick ribbed cuffs striped in sky, white high-tops with a little wing at each ankle.
# A basic (slacks.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (slacks.gd's JOGGERS lists them all).
extends RefCounted

const Slacks = preload("res://scripts/tall/basics/slacks.gd")

const NAME := "JoggersAngel"
const LABEL := "Joggers"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cloth": "#beb5a5",
	"worn": "#d8cfbe",
	"rib": "#f3ecdc",
	"stripes": "#6fa6d8",
	"stitch": "#b9b2a4",
	"cord": "#fdf8ea",
	"rope2": "#ecdcb4",
	"metal": "#e0a83c",
	"tape": {"col": "#6fa6d8", "edge": "#d9a036", "w": 0.017},
	"pocket_edge": "#d9a036",
	"wing": {"col": "#fdf9ee", "edge": "#e6b04a"},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Slacks.joggers(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
