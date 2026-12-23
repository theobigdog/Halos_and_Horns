# Stone Cold (demon; Dec 22, Ted: "some solid color demon options for people who want to camouflage, rather than hide as a
# prop"): a woman of weathered gray stone, cracked into blocks, head to toe. Everything is drawn by the shared builder,
# camo_body.gd (the look "stone"), on the shared women's figure. No aura and no set bonus, on purpose: they would
# give away someone who is hiding.
extends RefCounted

const CB = preload("res://scripts/tall/camo/camo_body.gd")

const NAME := "CamoStoneWoman"
const LABEL := "Stone Cold"
const ROLE := "demon"
const CROWN := ""                 # (they share the Camo horns: Characters.SET_CROWNS, HEAD_CROWNS)
const CROWN_LABEL := ""
const LOOK := "stone"
const WOMAN := true
const PALETTE := {"skin": "#928a7e"}   # (camo_body.gd's base: what bare skin on another outfit's pieces takes under this head)


static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	CB.add(LOOK, WOMAN, sk, slot)


static func hull() -> PackedVector3Array:
	return CB.hull(LOOK, WOMAN)


static func worn_hull() -> PackedVector3Array:
	return CB.worn_hull(LOOK, WOMAN)


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return CB.crown(LOOK, hull_pts, WOMAN)


static func wings(_skin := "") -> Node3D:
	return CB.wings(LOOK)
