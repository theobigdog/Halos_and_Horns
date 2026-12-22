# Knee-length cream shorts for any angel: a twisted sky and gold rope belt with a tassel, a sky-blue stripe corded in gold down each
# side, buttoned pocket flaps, turned cuffs, striped socks and pale blue sneakers.
# A basic (cloth.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (cloth.gd's JEANS, with SHORTS over it, lists them all).
extends RefCounted

const Cloth = preload("res://scripts/tall/basics/cloth.gd")

const NAME := "ShortsAngel"
const LABEL := "Cream shorts"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shorts",
	"cloth": "#e0cda6",
	"worn": "#eadbbb",
	"stitch": "#b8924e",
	"stitch_w": 0.0008,
	"metal": "#e0a83c",
	"stripe": {"col": "#6fa6d8", "edge": "#d9a036", "w": 0.018},
	"pipes": [{"x": 0.018, "col": "#d9a036", "r": 0.0026}, {"x": -0.018, "col": "#d9a036", "r": 0.0026}],
	"turnup": 0.042,
	"turnup_col": "#8fbce2",
	"turnup_edge": "#d9a036",
	"belt": {"kind": "rope", "col": "#6fa6d8", "metal": "#e6b04a", "tassel": "#8fbce2"},
	"rope2": "#e6b04a",
	"flaps": {"col": "#8fbce2", "edge": "#d9a036", "button": "#e0a83c"},
	"cargo": {"sides": [-1.0, 1.0], "a": 0.62, "y": 0.8, "w": 0.092, "h": 0.108, "col": "#e0cda6", "flap": "#8fbce2", "edge": "#d9a036", "button": "#e0a83c"},
	"shoe": "#8fbce2",
	"sole": "#fdfcf8",
	"sock_top": 0.29,
	"sock_stripes": [[0.022, 0.014, "#6fa6d8"], [0.046, 0.014, "#d9a036"]],
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Cloth.bottom(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
