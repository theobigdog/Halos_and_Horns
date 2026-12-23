# Rock Bottom (demon; Dec 22, Ted: "some solid color demon options for people who want to camouflage, rather than hide as a
# prop"): a man of weathered gray stone, cracked into blocks, head to toe. Everything is drawn by the shared builder,
# camo_body.gd (the look "stone"), on the shared men's figure. No aura and no set bonus, on purpose: they would
# give away someone who is hiding.
extends RefCounted

const CB = preload("res://scripts/tall/camo/camo_body.gd")

const NAME := "CamoStoneMan"
const LABEL := "Rock Bottom"
const ROLE := "demon"
const CROWN := "horns_camo"      # (one crown for all fourteen: it takes the material of the camouflage head it sits on,
const CROWN_LABEL := "Camo horns"   # Characters.HEAD_CROWNS; on any other head it is this stone)
const LOOK := "stone"
const WOMAN := false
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
