# A red and black flannel shirt for any demon, an ember line through its check: a folded collar, two buttons undone over a black
# T-shirt, sleeves rolled to the elbow, two flapped pockets with bone buttons, its tails burnt and still glowing. Dark leathery wings.
# A basic (fronts.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (fronts.gd's SHIRT lists them all).
extends RefCounted

const Fronts = preload("res://scripts/tall/basics/fronts.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "FlannelDemon"
const LABEL := "Singed flannel shirt"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shirt",
	"cloth": "#b3222a",
	"stitch": "#5a1a1c",
	"paint": {"weave_kind": 2, "weave_p": 0.0534, "col2": "#17141a", "col3": "#f0762a", "yoke_y": Vector2(1.806, 1.776), "arm_x": 0.205, "singe": 0.03, "ember": "#ff7a1c"},
	"turns": 8,
	"tee": "#222026",
	"tee_hem": 0.0,
	"edges": [[1.85, 0.05, 0.05], [1.8, 0.036, 0.036], [1.75, 0.011, 0.011], [1.715, -0.012, -0.013], [1.6, -0.0145, -0.0145], [1.05, -0.0145, -0.0145]],
	"lift": [[1.05, 0.0004], [1.7, 0.0004], [1.76, 0.0016], [1.81, 0.002], [1.86, 0.001]],
	"over": 0.0045,
	"button": "#e6dcc2",
	"metal": false,
	"buttons": [1.7, 1.618, 1.536, 1.454, 1.372, 1.29, 1.208],
	"pockets": [1.0, -1.0],
	"pocket": [0.1, 1.61, 0.092, 0.098],
	"flap": true,
	"ragged": 0.009,
	"collar": {"stand": [0.03, 0.021], "leaf": [0.02, 0.031, 0.072], "out": 0.28, "lie": 0.0085},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Fronts.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a2226"), Color("#120b0d"), Color("#24141a"), Color("#a03a2c"))
