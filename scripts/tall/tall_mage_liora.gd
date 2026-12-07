# Liora: a head variant on the tall Mage's body (Ted, Dec 7: the women's faces "could use a little work"). Her head,
# neck and long hair are liora_head.gd (an original face: warm caramel skin, large dark almond eyes, full lips in a warm
# smile, long glossy dark waves); her robe, boots, wings and crouch are the tall Mage's (tall_mage.gd), bare-headed (no
# hat, no circlet: the waves and the side-swept front are the point). The team halos sit on her hair's own hull.
# (The Mage's rather than the Rogue's body: the Rogue's capelet stands up round her neck under a thick knit scarf, and
# long hair falling past the shoulders would have to tent out over both; the Mage's open V neckline takes long hair
# cleanly, as her own head's does.)
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script.)
extends RefCounted

const M = preload("res://scripts/tall/tall_mage.gd")
const H = preload("res://scripts/tall/liora_head.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const NAME := "TallMageLiora"
const LABEL := "Mage (Liora)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = M.CROUCH
# (her skin as drawn: the Mage's robe, hands and neckline take it too, so nothing parts at the neck or wrists)
const PALETTE = H.PALETTE


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	if slot == "head":
		# (the long hair is laid over the Mage's figure: her cup and neckline set while it is built, as the Mage does)
		M._figure()
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		H.add(sk, role, pal)
		F.use_cup(F.CUP_C)
		F.use_open(-1.0)
	else:
		M.add_body(sk, slot, role, skin, false)


static func hull() -> PackedVector3Array:
	return H.hull()


# She wears her team's halos (no crown of her own): the golden halo, fitted to her hair.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("halo", ROLE, false, hull_pts)


static func wings(skin := "") -> Node3D:
	return M.wings(skin)
