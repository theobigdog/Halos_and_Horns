# The graveyard map's things to be (Dec 23 2026): a stone cross, an obelisk, a blessed and a damned headstone, an urn, a heap of
# leaves, a small lamp (E lights it and puts it out) and a harvest basket. Laid out as winter_props.gd; the shapes are in
# acre_shapes.gd. The stone is the graveyard's own limestone (flora_graves.gd); the structures of the set are acre_pieces.gd's.
extends RefCounted

# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Shapes: GDScript:
	get:
		if Shapes == null:
			Shapes = load("res://scripts/acre_shapes.gd")
		return Shapes

# id: [label, size, its palette sections]
const SPECS := {
	"acre_cross": ["Stone cross with a halo", Vector3(0.95, 1.75, 0.75), ["Graveyard"]],
	"acre_obelisk": ["Obelisk", Vector3(0.7, 1.9, 0.7), ["Graveyard"]],
	"acre_tablet_halo": ["Gravestone (blessed)", Vector3(0.95, 1.25, 0.55), ["Graveyard", "Heavenly garden"]],
	"acre_tablet_horns": ["Gravestone (damned)", Vector3(0.95, 1.3, 0.55), ["Graveyard", "Hell garden"]],
	"acre_urn": ["Stone urn, draped", Vector3(0.6, 1.35, 0.6), ["Graveyard", "Decorations"]],
	"acre_leaf_heap": ["Heap of autumn leaves", Vector3(1.2, 0.55, 1.1), ["Graveyard", "Plants/landscaping"]],
	"acre_lamp": ["Graveyard lamp", Vector3(0.42, 1.15, 0.42), ["Graveyard", "Lighting"]],
	"acre_basket": ["Harvest basket", Vector3(0.75, 0.7, 0.6), ["Graveyard", "Decorations", "Food"]],
}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][2] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": "Graveyard", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"acre_cross": Shapes.cross(root)
		"acre_obelisk": Shapes.obelisk(root)
		"acre_tablet_halo": Shapes.tablet_halo(root)
		"acre_tablet_horns": Shapes.tablet_horns(root)
		"acre_urn": Shapes.urn(root)
		"acre_leaf_heap": Shapes.leaf_heap(root)
		"acre_lamp": Shapes.lamp(root)
		"acre_basket": Shapes.basket(root)
	return root
