# Moss-green cargo pants for any demon: two big studded bellows pockets piped in ember orange, double knees, a webbing belt with a
# steel clasp and a chain at one hip, hems bloused over chunky black boots with ember laces and a buckle. A plain tail in the
# wearer's own skin.
# A basic (slacks.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (slacks.gd's CARGO lists them all, over cloth.gd's JEANS).
extends RefCounted

const Slacks = preload("res://scripts/tall/basics/slacks.gd")

const NAME := "CargoDemon"
const LABEL := "Cargo pants"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cloth": "#4b4a2d",
	"worn": "#615f3e",
	"stitch": "#e8701f",
	"stitch_w": 0.0009,
	"metal": "#b4b0a8",
	"pocket_edge": "#d95f1c",
	"flaps": {"col": "#3b3a25", "edge": "#d95f1c", "button": "#b4b0a8"},
	"knee": "#3b3a25",
	"pockets": {"col": "#4b4a2d", "flap": "#3b3a25", "edge": "#e0651c", "stud": "#c4c0b6"},
	"webbing": {"col": "#2c2a28", "edge": "#d95f1c", "metal": "#b8b4ac", "ring": true},
	"boot_strap": {"col": "#2e2a2c", "metal": "#c4c0b6"},
	"shoe": "#211f21",
	"sole": "#2a282b",
	"welt": "#c98f3e",
	"lace": "#ea6a1c",
	"tail": {},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Slacks.cargo(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
