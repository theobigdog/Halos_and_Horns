# The tall Barbarian angel as Rowan: the Barbarian's tunic, mantle, kilt, boots and wings (tall_barbarian.gd's "upper"
# and "lower" pieces, unchanged) under an original head of his own, rowan_head.gd: fair skin with a light outdoor tan, a
# square jaw under even stubble, hazel-green eyes, a wry lopsided grin, thick dark-brown hair swept back. Bare-headed;
# the team halos sit on his hair's own hull (the Barbarian's circlet is made for a shaved scalp: on this much hair it
# would sink in).
# (The Barbarian's bare forearms and hands are painted in the skin colour he is given: PALETTE's skin goes to every
# piece, so his face, neck and arms are one tone.)
extends RefCounted

const B = preload("res://scripts/tall/tall_barbarian.gd")
const RH = preload("res://scripts/tall/rowan_head.gd")
const NAME := "TallBarbarianRowan"
const LABEL := "Barbarian (Rowan)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
# (his skin as drawn: another man's upper or lower under his head takes it, so nothing parts at the neck or wrists)
const PALETTE = RH.PALETTE


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	if slot == "head":
		B.FurSway.ensure_bones(sk)    # (the kilt's helper bones, before the first K.put makes the skin)
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		RH.add(sk, role, pal)
	else:
		B.build(sk, slot, role, skin, false)


static func hull() -> PackedVector3Array:
	return RH.hull()


# (He wears his team's crowns: no crown of his own.)
static func crown(_hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "RowanCrown"
	return n


static func wings(skin := "") -> Node3D:
	return B.wings(skin)
