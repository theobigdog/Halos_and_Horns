# Vesper: a head variant on the Deep Lure's body (as Liora is on the tall Mage's). Her head, neck and long hair are
# vesper_head.gd (an original face: rich deep-brown skin, high sharp cheekbones, wide-set amber-gold almond eyes with a
# faint glow, full berry-brown lips in a closed smile, sleek glossy black hair from a deep side parting with a deep-teal
# sheen at its ends, a few tiny cyan lights on her cheekbones); everything else is the Deep Lure's (deeplure.gd): the
# scaled bodice with its sweetheart top and photophores, the pearls and choker, the forearm fins, the jellyfish bell,
# the stockings and slippers, the lionfish wings. Her skin is handed to that body too, so her neck, shoulders, arms
# and the stockings' undertone are the face's own brown.
# Crown: the team's horns (Devil horns by default), fitted to her hair's own hull, as Liora wears the team's halos.
# The Deep Lure's angler lure is still hers to pick in the Wardrobe; as her default it hung its cyan bulb and light in
# front of her brow, which is the face this variant is for.
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script.)
extends RefCounted

const DL = preload("res://scripts/tall/deeplure.gd")
const H = preload("res://scripts/tall/vesper_head.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const NAME := "DeepLureVesper"
const LABEL := "Deep Lure (Vesper)"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
# (her skin as drawn: the Deep Lure's bodice, arms and stockings take it too, so nothing parts at the neck or wrists)
const PALETTE = H.PALETTE


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	# (her figure set as the Deep Lure's add() sets it: the D cup and the sweetheart's opening, while any piece is built;
	# the long hair is laid over that bust and those shoulders)
	DL._figure()
	if slot == "head":
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		H.add(sk, role, pal)
	else:
		# (her neck is the same table as the Deep Lure's head's, so the choker fits it as it is)
		DL._add(sk, slot, role, skin)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func hull() -> PackedVector3Array:
	return H.hull()


# She wears her team's horns (no crown of her own): the Devil horns, fitted to her hair.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("horns", ROLE, false, hull_pts)


static func wings(skin := "") -> Node3D:
	return DL.wings(skin)
