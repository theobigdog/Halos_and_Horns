# A knee-length pleated skirt for any angel (a kilt on the men): deep sky blue, two cream bands and a gold cord above the hem, a cream
# waistband with two gold buttons, cream knee socks striped in sky, tan strap loafers, blue shorts under it all.
# A basic (skirt.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (skirt.gd's PLEATED lists them all).
extends RefCounted

const Skirt = preload("res://scripts/tall/basics/skirt.gd")

const NAME := "PleatsAngel"
const LABEL := "Pleated skirt"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = Skirt.CROUCH
const LOOK := {
	"cloth": "#4c7db6",
	"stitch": "#3b659a",
	"bands": [[0.036, 0.021, "#f6eed9"], [0.073, 0.01, "#f6eed9"]],
	"cord": "#e2a93e",
	"cord_at": 0.02,
	"waist": "#f4ecd8",
	"metal": "#e0a83c",
	"shorts": "#4c7db6",
	"sock": "#f7f1e2",
	"sock_stripes": [[0.02, 0.014, "#6fa6d8"], [0.046, 0.014, "#6fa6d8"]],
	"shoe": "#b67a45",
	"sole": "#6b4526",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "lower":
		Skirt.pleated(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return Node3D.new()
