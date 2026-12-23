# Knee-length charcoal shorts for any demon: buckled straps round one thigh, a studded pocket on the other, red piping, a rolled raw
# hem, striped socks in chunky black boots. A plain tail in the wearer's own skin.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS, with SHORTS over it, lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "ShortsDemon"
const LABEL := "Charcoal shorts"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shorts",
	"cloth": "#34313a",
	"worn": "#433f4a",
	"stitch": "#c23a24",
	"stitch_w": 0.0009,
	"metal": "#c4c0bc",
	"belt": {"kind": "leather", "col": "#1c191c", "buckle": "frame", "metal": "#c4c0bc"},
	"pocket_edge": "#b02a22",
	"pipes": [{"x": 0.0, "col": "#cc2e22", "r": 0.0036}],
	"turnup": 0.026,
	"turnup_col": "#55505c",
	"turnup_edge": "#cc2e22",
	"straps": {"col": "#1c191c", "metal": "#c4c0bc", "ys": [0.845, 0.765]},
	"cargo": {"sides": [1.0], "a": 1.05, "y": 0.8, "w": 0.108, "h": 0.128, "col": "#2a272f", "edge": "#cc2e22", "stud": "#c4c0bc"},
	"feet": "boot",
	"shoe": "#1d1b1e",
	"sole": "#2c292d",
	"welt": "#d8a43c",
	"lace": "#cc2e22",
	"boot_top": 0.255,
	"sock": "#201d22",
	"sock_top": 0.375,
	"sock_stripes": [[0.016, 0.018, "#cc2e22"], [0.052, 0.018, "#cc2e22"]],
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
