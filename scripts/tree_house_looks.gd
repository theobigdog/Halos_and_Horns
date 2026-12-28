# The tree house's other looks (Dec 27: "a few angel themed, a few demon themed, and a few human themed"), after the patched boards it came with
# (everything_must_go_big.gd): each a house of its own, but the same deck, stair, railing, doorway and windows under a roof of its own
# (tree_house_looks_parts.gd). A map stores the look's number: new ones go at the end.
extends RefCounted

const Pen = preload("res://scripts/yard_sale_pen.gd")
const Angel = preload("res://scripts/tree_house_looks_angel.gd")
const Demon = preload("res://scripts/tree_house_looks_demon.gd")
const Human = preload("res://scripts/tree_house_looks_human.gd")

const NAMES := ["Heavenly: cloud chapel", "Heavenly: gilded aviary", "Heavenly: star lookout", "Hellish: bone nest", "Hellish: iron forge", "Hellish: thorn lair",
	"Pirate lookout", "Crayon clubhouse", "Camouflage scout hut"]


static func draw(k: Pen, i: int) -> void:   # (i: 0 the first of NAMES)
	[Angel, Demon, Human][i / 3].draw(k, i % 3)
