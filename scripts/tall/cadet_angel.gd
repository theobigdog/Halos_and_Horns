# The Oddest Cadet, the angel (Dec 26): a space cadet whose flight suit is half modular synthesizer. The clean signal: ivory
# cloth, walnut cheeks, amber, cyan and pink lights, soft round waves. The same patch overdriven is cadet_demon.gd.
# On the shared men's figure (tall_figure_m.gd), so his head, upper and lower mix with every other man's:
#   - the suit (cadet_suit.gd), the helmet (cadet_helmet.gd), both drawn in either palette of cadet_look.gd;
#   - his crown (cadet_angel_halo.gd, "waveform_halo") and his wings (cadet_angel_wings.gd).
# Gloves, neck seal and visor hide his skin, so a Wardrobe skin color changes nothing on him.
extends RefCounted

const S = preload("res://scripts/tall/cadet_suit.gd")
const H = preload("res://scripts/tall/cadet_helmet.gd")
const CR = preload("res://scripts/tall/cadet_angel_halo.gd")
const W = preload("res://scripts/tall/cadet_angel_wings.gd")

const NAME := "CadetAngel"
const LABEL := "The Oddest Cadet"
const ROLE := "angel"
const CROWN := "waveform_halo"
const CROWN_LABEL := "Waveform halo"
const VARIANT := "angel"                 # cadet_look.gd VARIANTS
const PALETTE := {"skin": "#e8bf9f"}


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
