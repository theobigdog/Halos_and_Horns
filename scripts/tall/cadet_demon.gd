# The Oddest Cadet, the demon (Dec 26): the angel's synthesizer (cadet_angel.gd) overdriven: charcoal and plum cloth, hot
# magenta, orange and violet lights, waves clipped square.
# On the shared men's figure (tall_figure_m.gd), so his head, upper and lower mix with every other man's:
#   - the suit (cadet_suit.gd), the helmet (cadet_helmet.gd), both drawn in either palette of cadet_look.gd;
#   - his crown (cadet_demon_horns.gd, "horns_patch") and his wings (cadet_demon_wings.gd).
# Gloves, neck seal and visor hide his skin, so a Wardrobe skin color changes nothing on him.
extends RefCounted

const S = preload("res://scripts/tall/cadet_suit.gd")
const H = preload("res://scripts/tall/cadet_helmet.gd")
const CR = preload("res://scripts/tall/cadet_demon_horns.gd")
const W = preload("res://scripts/tall/cadet_demon_wings.gd")

const NAME := "CadetDemon"
const LABEL := "The Oddest Cadet"
const ROLE := "demon"
const CROWN := "horns_patch"
const CROWN_LABEL := "Patch-cable horns"
const VARIANT := "demon"                 # cadet_look.gd VARIANTS
const PALETTE := {"skin": "#b8281e"}


static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	match slot:
		"head":
			H.add(sk, VARIANT)
		"upper":
			S.add_upper(sk, VARIANT)
		"lower":
			S.add_lower(sk, VARIANT)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return CR.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return W.wings()


# Every shader he is drawn with (fx_warmup.gd).
static func materials() -> Array:
	return S.materials(VARIANT) + H.materials(VARIANT) + CR.materials() + W.materials()
