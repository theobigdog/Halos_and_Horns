# A washed bone-gray tank top for any demon: a scooped neck and deep armholes bound in black, three claw slashes across the front with
# dark red showing in them, a torn hem over a black layer, studded black wristbands. The shoulders and arms are bare: the wearer's own
# skin. Dark leathery wings.
# A basic (tank.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (tank.gd's TANK lists them all).
extends RefCounted

const Tank = preload("res://scripts/tall/basics/tank.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "TankDemon"
const LABEL := "Clawed tank top"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cloth": "#cbc4b4",
	"stitch": "#8f887a",
	"bind": "#1f1d21",
	"print": "claws",
	"print_at": [0.0, 1.47, 0.16],
	"print_cols": ["#8a1d24", "#430e13", "#a89f8c"],
	"under": {"col": "#232126", "drop": 0.03, "edge": ""},
	"bands": {"col": "#1f1c1e", "studs": "#c9c6c0"},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Tank.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#c4452f", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a2226"), Color("#120b0d"), Color("#24141a"), Color("#a03a2c"))
