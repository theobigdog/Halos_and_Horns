# The tall Knight angel as Amari (Dec 7: Ted wanted better men's faces): the Knight's armour, cape and wings
# (knight.gd's "upper" and "lower" pieces, unchanged) under an original head of his own, amari_head.gd: deep brown skin,
# a big warm open smile, a close crop with a crisp line-up and a fade, a neatly trimmed short beard. Bare-headed like
# knight_bare.gd; the team halos sit on his hair's own hull.
# (The Knight's body, not the Barbarian's: the Knight is armoured from the gorget down, so no skin of the body shows
# and nothing has to match the head's colour; the Barbarian's bare forearms are painted in his own skin tone.)
extends RefCounted

const Kn = preload("res://scripts/tall/knight.gd")
const AH = preload("res://scripts/tall/amari_head.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const NAME := "TallKnightAmari"
const LABEL := "Knight (Amari)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = Kn.CROUCH
# (his skin as drawn: another man's upper or lower under his head takes it, so nothing parts at the neck or wrists)
const PALETTE = AH.PALETTE


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	if slot == "head":
		Sway.ensure_bones(sk)    # (the cape's helper bones, before the first K.put makes the skin)
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		AH.add(sk, role, pal)
	else:
		Kn.add_body(sk, slot, role, skin_hex, false)


static func hull() -> PackedVector3Array:
	return AH.hull()


static func crown(h: PackedVector3Array) -> Node3D:
	return Kn.crown(h)


static func wings(skin := "") -> Node3D:
	return Kn.wings(skin)
