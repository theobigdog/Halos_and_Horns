# Solenne: a head variant on the Lighthouse Keeper's body. Her head, neck and long hair are solenne_head.gd (an
# original face: fair, warm skin with a golden glow and a few freckles, bright blue-green eyes, a wide open smile, long
# honey-blonde waves); her cable-knit sweater, oilskin coat, skirt, boots, lantern and wings are the Lighthouse
# Keeper's (lightkeeper.gd), unchanged. The long hair lies over the coat's shawl collar (her head reads the coat's own
# meshes to keep every lock outside it). The team halos sit on her hair's own hull.
# (Its own script rather than a subclass: Characters reads NAME, LABEL and ROLE off the script.)
extends RefCounted

const LK = preload("res://scripts/tall/lightkeeper.gd")
const H = preload("res://scripts/tall/solenne_head.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const NAME := "LightkeeperSolenne"
const LABEL := "Lighthouse Keeper (Solenne)"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const CROUCH = LK.CROUCH
# (her skin as drawn: the Lighthouse Keeper's hands and the sweater's V-neck take it too, so nothing parts at the neck
# or wrists)
const PALETTE = H.PALETTE


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	if slot == "head":
		# (the long hair is laid over the Lighthouse Keeper's figure and coat: her cup and V-neck set while it is built)
		LK._figure()
		var pal := {}
		if skin_hex != "":
			pal["skin"] = skin_hex
		H.add(sk, role, pal)
		F.use_cup(F.CUP_C)
		F.use_open(-1.0)
	else:
		LK.add(sk, slot, role, skin)


static func hull() -> PackedVector3Array:
	return H.hull()


# She wears her team's halos (no crown of her own): the golden halo, fitted to her hair.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("halo", ROLE, false, hull_pts)


static func wings(skin := "") -> Node3D:
	return LK.wings(skin)
